extends Node3D
## Kiitos kabinetissa (main.gd _start_kabinetti, docs/pelin-sisalto.md "Kabinetti", suunnitelma docs/suunnitelma-kuristus.md
## kohta 6): Maken kuristuksesta pelastettu tanssija tanssii pelaajalle Titty Twisterin verhotussa kabinetissa
## (kabinetti.gd). Vaiheet: sisaan, tanssi, tuoli, nojaus, yla, heitto, tupsut, lahella, valinta.
## Yläosa lähtee kuten lavaesityksessä (kaarmetanssi.gd): kädet sivukautta selän taakse solmulle, solmu auki ja yläosa
## oikeaan käteen (character.gd set_top_visible: nännilaput näkyviin, ilman lappuja ei riisuta), pyöritys pään yllä ja heitto.
## Yläosa (bikini_rekvisiitta.gd) lentää istujan päähän ja jää sinne loppuun asti. Sen jälkeen tupsuliike kuten lavalla
## (kaarmetanssi.gd ohjelma_tupsut): kädet lanteilla, hartioiden shimmy ja lantion ympyrät, tupsut (tupsut.gd) pyörivät ensin
## vastakkaisiin suuntiin (propellit) ja sitten samaan suuntaan. Valinta "jää vielä hetkeksi": lamppu sammuu, verho
## sulkeutuu, ruutu mustaksi ja alateksti.
## Sisältövahti (_vahti, testi tools/testit/kaarme_kuristus.gd osa 9): alaosa aina näkyvissä, ei Genitals-verkkoa, ja kun
## yläosa on pois, nännilaput näkyvät (muuten yläosa takaisin). Laput peittävät, joten tanssija saa näkyä edestä
## (käyttäjän päätös 2026-12-22; suunnitelman kohdan 6 alkuperäinen sääntö vaati kameran tanssijan taakse).
## Hahmot ovat kopioita (Looks.make, kb.STRIPPARI_LOOK ja Looks.player), jotka vapautetaan lopuksi. Kehys (palkit, busy)
## cutscene.gd kehys_alku/kehys_loppu. finished(valinta): "jaa" tai "kiitos", ruudun ollessa musta.
## Avaruudet: solmu on kb:n lapsi origossa, joten paikat ovat baarin avaruudessa; hahmon avaruudessa eteen -Z, oikea +X.

signal finished(valinta: String)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Tanssiliike := preload("res://scripts/tanssiliike.gd")
const Kabinetti := preload("res://scripts/kabinetti.gd")
const Contact := preload("res://scripts/contact.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const Kaarmetanssi := preload("res://scripts/kaarmetanssi.gd")
const Rekvisiitta := preload("res://scripts/bikini_rekvisiitta.gd")
const Tanssikeho := preload("res://scripts/tanssikeho.gd")
const L := preload("res://scripts/tanssiliikkeet.gd")

## Vaiheen kesto (s) ja kohta, johon testi pysähtyy (test_pysayta).
const VAIHEET := {"sisaan": [5.5, 4.6], "tanssi": [12.0, 7.5], "tuoli": [10.5, 4.5], "nojaus": [7.5, 5.0], "yla": [8.0, 5.8],
	"heitto": [5.0, 3.7], "tupsut": [12.5, 5.5], "lahella": [7.0, 4.4], "valinta": [10.0, 2.5]}
const JARJESTYS := ["sisaan", "tanssi", "tuoli", "nojaus", "yla", "heitto", "tupsut", "lahella", "valinta"]
## Tanssijan perusilme vaiheittain (ilmeet.gd ILMEET, docs/ilmeet.md). Lisäksi: kumarruksessa silmänisku (NISKU_T s
## vaiheen alusta), poskisuukossa pusu (_w.suukko) ja lähtiessä silmänisku repliikin perään.
const ILME := {"sisaan": "hymy", "tanssi": "vietteleva", "tuoli": "vietteleva", "nojaus": "vietteleva", "yla": "vietteleva",
	"heitto": "nauru", "tupsut": "hymy", "lahella": "hymy", "valinta": "hymy"}
const NISKU_T := 2.2
## Tanssivaihe tanssikeholla (tanssikeho.gd, docs/tanssi.md) kuten lavalla mutta ilman käärmettä: kädet ovat vapaat.
## 16 iskua = vaiheen 12 s. Alussa ja lopussa seisonta kädet sivuilla: keho häivytetään animaatiosta (Idle) sisään ja
## ulos (KAB_HAIVYTYS s) ennen kierrosta tuolin ympäri (Walk_Formal), ja liikkeiden välissä kädet kulkevat kaarena
## olkapään ympäri (tanssiliikkeet.gd sekoita). Hahmo pysyy kasvot istujaan (pohja_kierto), liikkeet kiertävät sitä.
const KAB_BPM := 80.0
const KAB_HAIVYTYS := 0.7


static func ohjelma_kabinetti() -> Array:
	return [
		# Kädet liukuvat vyötäröltä rinnan ja kasvojen sivuja pitkin hiuksiin (riippuvista käsistä suoraan hiuksiin
		# käsivarret nousivat siipinä sivujen kautta).
		[L.seisonta, 2.0, L.vartalolla, {"nimi": "alku", "voima": 0.3, "mista": 2.0, "mihin": 0.0, "kesto": 2.0}],
		[L.keinunta, 3.0, L.hiuksissa, {"nimi": "keinunta"}],  # kädet hiuksissa, lantio keinuu
		[L.kahdeksikko, 4.0, L.vartalolla, {"nimi": "kahdeksikko", "mista": 0.0, "mihin": 3.0, "kesto": 3.5}],  # kädet pään sivuilta lanteille
		[L.hiusheitto, 2.0, L.lanteilla, {"nimi": "hiusheitto", "voima": 0.8}],
		[L.aalto, 3.0, L.reisilla, {"nimi": "aalto", "jakso": 3.0, "u": 0.25, "u2": 0.5, "kesto": 2.5}],  # kehoaalto istujaa kohti
		[L.seisonta, 2.0, L.lanteilla, {"nimi": "lepo", "voima": 0.3}],  # kädet lanteilla (riippuvat kädet osuivat reisiin)
	]


## Tupsuliikkeen jaksot [kesto s, tila] (0 rauhallinen, 1 propellit, 2 samaan suuntaan), lavan tupsuohjelman tapaan.
const TUPSU_JAKSOT := [[1.5, 0], [5.0, 1], [1.0, 0], [5.0, 2]]
const EDESSA := 1.2  # m tuolin keskeltä tanssijan paikkaan tuolin edessä
const NOJA_Z := 0.68  # m tuolin keskeltä jalkoihin, kun tanssija nojaa käsinojiin
const KIERTO := Vector3(1.2, 0.86, 0.72)  # kierros tuolin ympäri: puoliakselit eteen, taakse ja sivulle
## Yläosa: kumarrus suoristuu Y_ALKU s, sitten lavaesityksen riisumisen aikataulu (Kaarmetanssi.R_REACH, R_KNOT, R_OFF).
const Y_ALKU := 1.5
const Y_PITO := 0.8  # s yläosa irti -> käsi sivulla pitämässä
## Heitto: käsi pään yli (H_YLI), pyöritys (H_PYORI asti), heittoliike, irrotus H_IRTI, lento H_LENTO istujan päähän,
## käsi alas H_PALUU mennessä.
const H_YLI := 0.5
const H_PYORI := 1.7
const H_IRTI := 1.95
const H_HEITTO := 2.15
const H_LENTO := 0.55
const H_PALUU := 3.0
const SEINA := 0.3  # kamera vähintään näin kaukana kabinetin seinälinjasta (seinä 0,1 m ja verholaskokset)
const RAKO_T := 0.008  # m: kämmenen tavoiterako selkänojaan ja käsinojaan (_kammen_korkeus)
const KORJ_VALI := 3  # ruutua: kämmenen raon mittausväli
const KIERTO_R := -0.35  # rad: oikean kämmenen kierto sormien ympäri solmulla (ranteen kierto rajoihin)

var kb: Node3D
var cs: Node  # cutscene.gd
var lyhyt := false  # nähty jo: alku hyppää tuolin kierrokseen
var cast := {}  # testikoukku: dancer, player, chair, cam, prop
var test_pysayta := {}
var test_odottaa := ""
var rikkeet := 0  # _vahti: ruudut, joilla sisältöehto ei täyttynyt (korjattiin heti)
var tupsutila := -1  # tupsuliikkeen jakso (TUPSU_JAKSOT), -1 muulloin

var _kab: Node3D
var _tuoli: Node3D
var _d: Node3D
var _p: Node3D
var _cam: Camera3D
var _prop: MeshInstance3D  # bikini_rekvisiitta.gd
var _hattu := Transform3D()  # yläosan paikka istujan pään luun avaruudessa (_kiinnita_hattu)
var _hattu_ba: BoneAttachment3D
var _knot := Vector3.ZERO  # yläosan selkäsolmu tanssijan lepoasennossa (Kaarmetanssi.solmu)
var _musta: ColorRect
var _teksti: Label
var _keys: Control
var _vaihe := ""
var _vt := 0.0
var _t := 0.0
var _alkoi := -1.0
var _paattyy := false
var _f := Vector3(-1, 0, 0)  # tuolin etusuunta (istujan katse)
var _s := Vector3(0, 0, 1)  # tuolin sivu (paikallinen +X)
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _suu := Vector3.ZERO  # tanssijan huulet pään luun avaruudessa
var _suu_eteen := Vector3.ZERO  # kasvojen etusuunta pään luun avaruudessa (huulten vaakasuunta luusta, _mittaa_suu)
## Pusun (ilmeet.gd suu_torvi) huulten ulkonema täydellä painolla (m): ilmetestin suurin siirto 15 mm, huulten keskellä
## noin 12 mm. Mitattu pinta (Pose.limb_points) on ilman muotoavaimia, joten suukon kohde lasketaan ulkoneman kanssa.
const PUSU_ULKONEMA := 0.012
var _poski := Vector3.ZERO  # istujan poski pään luun avaruudessa
var _juuri := Vector3.ZERO  # nojauksen vartalon siirto (säätö suusta poskeen)
var _jalat := {}  # lr -> [alku, kohde] jalkaterän paikka baarin avaruudessa (nojaus)
var _w := {"noja": 0.0, "suukko": 0.0, "lantio": 0.0, "reaktio": 0.0}
var _keho: Tanssikeho  # tanssivaihe (ohjelma_kabinetti)
var _kab_pohja := 0.0  # tanssivaiheen kasvojen suunta (rad), kohti istujaa
var _repliikki := ""
var _valo := 1.0  # lampun teho 0..1 (_kab.himmennys)
var _laskeutui := -1.0  # s heiton alusta, kun yläosa osui päähän (< 0 = ei vielä)
var _ulkona := false  # verhon ulkopuolinen loppukuva: hahmot pimeässä piilossa
var _paa_y := 1.58  # tanssijan pään luun korkeus seistessä (mitataan alussa)


func start() -> void:
	_kab = kb.kabinetti
	_tuoli = _kab.tuoli
	_f = Kabinetti.TUOLI_ETU
	_s = (_tuoli.basis * Vector3.RIGHT).normalized()
	cs.kehys_alku()
	kb.walker.visible = false
	for who in kb._bubbles:  # väen kuplat pois kohtauksen ajaksi
		kb._bubbles[who].text = ""
	var cl := CanvasLayer.new()
	cl.layer = 16
	add_child(cl)
	_musta = ColorRect.new()
	_musta.color = Color(0, 0, 0, 0)
	_musta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_musta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_musta)
	_teksti = Label.new()
	_teksti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_teksti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_teksti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_teksti.add_theme_font_size_override("font_size", 30)
	_teksti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_teksti)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	cl.add_child(_keys)
	await _himmene(1.0, 0.4)
	# Hahmot paikoilleen mustan aikana.
	kb.stage_dancer.visible = false  # "tauolla"
	_kab.katto.visible = true
	_kab.vasta.light_energy = 0.55
	_kab.verho_auki(0.0)
	_valo = 1.0
	_kab.himmennys(_valo)
	_d = Looks.make(self, kb.STRIPPARI_LOOK)
	# Liiketyyli (keinuva kävely) vain kävelyihin: sisääntulossa ja kierroksessa rungon ohitukset ovat nollassa, joten
	# tyyli on päällä. Seisontavaiheet ovat esityksen omaa koreografiaa animaation perusasennon päällä.
	_d.set_tyyli_osat(true, false)
	_p = Looks.make(self, Looks.player())
	_p.position = _tuoli.position + _f * 0.2
	_p.play("Sitting_Idle", 0.0)
	_d.position = _ovi_paikka()
	_d.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.near = 0.03
	add_child(_cam)
	_cam.current = true
	_prop = Rekvisiitta.new()
	_prop.setup(self)
	_prop.floor_y = 0.0
	cast = {"dancer": _d, "player": _p, "chair": _tuoli, "cam": _cam, "prop": _prop}
	for i in 7:  # verkko paistetaan vasta muutaman ruudun kuluttua (Pose.sit)
		await get_tree().process_frame
	Pose.sit(_p, _tuoli, Pose.RENTO)  # selkä selkänojassa: kasvojen väliin jää tilaa kumarrukselle
	await get_tree().process_frame
	_knot = Kaarmetanssi.solmu(_d)
	_paa_y = _d.bone_position("Head").y
	_mittaa_suu()
	_alkoi = _t
	_vaihda("tuoli" if lyhyt else "sisaan")
	_kamera(0.0, true)
	Sfx.music_play(1.5, 0.0, Sfx.SONG_KABINETTI)
	await _himmene(0.0, 0.6)


func _himmene(a: float, s: float) -> void:
	var tw := create_tween()
	tw.tween_property(_musta, "color:a", a, s)
	await tw.finished


func _ovi_paikka() -> Vector3:
	return Vector3((Kabinetti.AUKKO.x + Kabinetti.AUKKO.y) / 2.0, 0, Kabinetti.ALUE.end.y + 0.35)


func _edessa() -> Vector3:
	return _tuoli.position + _f * EDESSA


func _vaihda(v: String) -> void:
	if _vaihe == "tanssi" and _keho != null:
		_keho.vapauta()
		_keho = null
	_vaihe = v
	_vt = 0.0
	_ilme(ILME.get(v, "neutraali"))
	if v != "tupsut":
		_tupsut_lepo()
	match v:
		"sisaan":
			_d.play("Walk_Formal", 0.0, 0.8)
		"tuoli":
			if lyhyt:
				_d.position = _edessa()
			_d.play("Walk_Formal", 0.35, 0.72)
		"nojaus":
			_d.play("Idle", 0.35)
			_aseta_jalat()
		"yla", "tupsut":
			_d.play("Idle", 0.3)
		"lahella":
			_aseta_jalat()
			_etsi_poski()
			_sano("")
		"valinta":
			_d.play("Idle", 0.3)


## Nojauksen askel: jalat nykyisestä paikasta istujan jalkojen ulkopuolelle.
func _aseta_jalat() -> void:
	var oik := -_f.cross(Vector3.UP).normalized()  # tanssija katsoo istujaan (-_f): oikea käsi
	for lr: String in ["_l", "_r"]:
		_jalat[lr] = [_d.transform * _d.bone_position("foot" + lr) * Vector3(1, 0, 1),
			_tuoli.position + _f * NOJA_Z + oik * (0.29 if lr == "_r" else -0.29)]


# --- Kulku -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if _vaihe == "" or _paattyy:
		_vahti()
		return
	var raja: Array = VAIHEET[_vaihe]
	test_odottaa = ""
	if test_pysayta.get(_vaihe, false) and _vt >= float(raja[1]):
		test_odottaa = _vaihe
	else:
		_vt += delta
	_keys.set_text(_ohje_nyt())
	if _vaihe != "valinta":
		if _t - _alkoi > 1.0 and Input.is_action_just_pressed("mount"):
			ohita()
			return
	else:
		if _vt > 0.4:
			if Input.is_action_just_pressed("interact"):
				valitse("jaa")
				return
			if Input.is_action_just_pressed("mount") or _vt >= float(raja[0]):
				valitse("kiitos")
				return
	_koreografia(delta)
	_ilmeet_nyt(delta)
	_istujan_katse(delta)
	_kamera(delta)
	_vahti()
	if _vt >= float(raja[0]) and _vaihe != "valinta":
		_vaihda(JARJESTYS[JARJESTYS.find(_vaihe) + 1])


func _ohje_nyt() -> String:
	if _vaihe == "valinta":
		return "%s jää vielä hetkeksi   %s kiitä ja lähde" % [Settings.cap("interact"), Settings.cap("mount")]
	return "%s ohita" % Settings.cap("mount")


## Suoraan valintaan lyhyen mustan kautta. Kädessä tai ilmassa oleva yläosa menee istujan päähän.
func ohita() -> void:
	if _paattyy or _vaihe == "valinta":
		return
	_paattyy = true
	await _himmene(1.0, 0.2)
	_sano("")
	if _prop.state == Rekvisiitta.HELD or _prop.state == Rekvisiitta.FLYING:
		_kiinnita_hattu()
	if _keho != null:  # ohitus kesken tanssin: lantion siirto ja kierto pois ennen kuin hahmo asetetaan
		_keho.vapauta()
		_keho = null
	_d.clear_ik()
	_d.clear_overrides()
	_d.position = _edessa()
	_d.rotation.y = B.yaw_to(-_f)
	for k: String in ["noja", "suukko", "reaktio"]:
		_w[k] = 0.0
	_juuri = Vector3.ZERO
	_vaihda("valinta")
	_kamera(0.0, true)
	_paattyy = false
	await _himmene(0.0, 0.25)


func valitse(v: String) -> void:
	if _paattyy or _vaihe != "valinta":
		return
	_paattyy = true
	_keys.set_text("")
	if v == "jaa":
		# Tanssija ojentaa kätensä, lamppu sammuu, kuva siirtyy verhon ulkopuolelle, verho sulkeutuu ja ruutu pimenee.
		_ilme("vietteleva")
		var tk := create_tween()
		tk.tween_method(_ojenna, 0.0, 1.0, 0.7)
		tk.tween_interval(0.5)
		await tk.finished
		var tw := create_tween()
		tw.tween_method(_valoksi, _valo, 0.0, 0.4)
		await tw.finished
		# Pimeässä kabinetissa hahmoja ei näy verhon raosta: piiloon ennen ulkokuvaa.
		_ulkona = true
		_d.visible = false
		_p.visible = false
		_kab.varattu.visible = true
		_kab.katto.visible = false
		var ulkona := Vector3(Kabinetti.PISTE.x - 0.5, 1.6, Kabinetti.PISTE.z + 2.3)
		_cam.fov = 50.0
		_cam.look_at_from_position(kb.to_global(ulkona), kb.to_global(Vector3(Kabinetti.PISTE.x, 1.45, Kabinetti.ALUE.end.y)), Vector3.UP)
		_kab.vasta.light_energy = 0.0
		Sfx.play("cloth", -3.0, 0.8)
		var tv := create_tween()
		tv.tween_method(_kab.verho_auki, 0.7, 0.0, 1.1).set_trans(Tween.TRANS_SINE)
		tv.tween_interval(0.9)
		await tv.finished
		await _odota_testia("verho")
		await _himmene(1.0, 0.7)
		_teksti.text = "...ja sitten verho vedettiin kiinni."
		await get_tree().create_timer(2.5).timeout
		_teksti.text = ""
	else:
		_sano("Tule toistekin. Make muistaa sut.")
		await get_tree().create_timer(1.9).timeout
		if _d.ilmeet != null:
			_d.ilmeet.hetki("silmanisku", 0.9)
		await get_tree().create_timer(0.7).timeout
	cs.kehys_loppu(_valmis.bind(v))


func _valoksi(k: float) -> void:
	_valo = k
	_kab.himmennys(k)


## Oikea käsi istujaa kohti, kämmen ylöspäin.
func _ojenna(w: float) -> void:
	var olka: Vector3 = _d.bone_position("upperarm_r")
	var k := smoothstep(0.0, 1.0, w)
	var p := (olka + Vector3(0.14, -0.42, -0.12)).lerp(olka + Vector3(0.02, -0.18, -0.46), k)
	_d.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", p, olka + Vector3(0.3, -0.5, 0.1))
	_d.set_ik_orient("arm_r", Pose.palm_basis(_d, "_r", Vector3(0, -0.1, -1), Vector3.UP), k)
	_d.set_open_hand("_r", 0.6 * k)


func _odota_testia(nimi: String) -> void:
	while test_pysayta.get(nimi, false):
		test_odottaa = nimi
		await get_tree().process_frame
	test_odottaa = ""


## Ruutu on musta: kabinetti ennalleen ja hahmot pois.
func _valmis(v: String) -> void:
	_sano("")
	_kab.himmennys(1.0)
	_kab.vasta.light_energy = 0.0
	_kab.katto.visible = false
	_kab.verho_auki(0.0)
	_kab.varattu.visible = false
	kb.stage_dancer.visible = true
	finished.emit(v)
	queue_free()


## Tanssijan repliikki tekstityksenä palkin yläpuolella (kupla leikkautuisi yläpalkkiin). Suu liikkuu tanssijalla.
func _sano(t: String) -> void:
	if t == _repliikki:
		return
	_repliikki = t
	cs._sub.text = "Tiffany: \"%s\"" % t if t != "" else ""
	if t != "":
		Sfx.speak("muu", t, _d)


func _ilme(i: String) -> void:
	if _d != null and is_instance_valid(_d) and _d.ilmeet != null:
		_d.ilmeet.aseta(i)


## Vaiheen sisäiset ilmeet: silmänisku kumarruksen pohjalla ja pusu poskisuukon ajan.
func _ilmeet_nyt(delta: float) -> void:
	if _d == null or _d.ilmeet == null:
		return
	if _vaihe == "nojaus" and _vt >= NISKU_T and _vt - delta < NISKU_T:
		_d.ilmeet.hetki("silmanisku", 1.1)
	elif _vaihe == "lahella":
		_ilme("pusu" if _w.suukko > 0.35 else "hymy")


# --- Sisältövahti ------------------------------------------------------------------

## Joka ruutu: alaosa näkyvissä, ei Genitals-verkkoa, ja yläosan ollessa pois nännilaput näkyvät. Rike korjataan heti
## (alaosa näkyviin, yläosa takaisin) ja lasketaan (rikkeet).
func _vahti() -> void:
	if _d == null or not is_instance_valid(_d):
		return
	var osat: Dictionary = Mpfb.meshes(_d.skeleton)
	var housut: MeshInstance3D = osat.get("Pants_bikini")
	var syy := ""
	if housut == null:
		syy = "ei bikinihousuja"
	elif not housut.visible:
		syy = "housut piilossa"
		housut.visible = true
	if osat.has("Genitals"):
		syy = "sukuelinverkko"
	if not _d.top_visible() and (_d.tupsut == null or not _d.tupsut.pasty_visible()):
		_d.set_top_visible(true)  # ei lappuja: yläosa takaisin
		syy = "yläosa pois ilman lappuja"
	# Rike lasketaan vain, kun tanssija näkyy: mustan ruudun aikana (tulo, ohitus, loppu) asu voi olla kesken vaihdon.
	if syy != "" and _d.is_visible_in_tree() and (_musta == null or _musta.color.a < 0.99):
		rikkeet += 1
		print("KABINETTI SISÄLTÖVAHTI %s: %s (%.1f s)" % [_vaihe, syy, _vt])


func _yla_pois_kuvassa() -> bool:
	return not _d.top_visible() or JARJESTYS.find(_vaihe) >= JARJESTYS.find("yla")


# --- Koreografia -------------------------------------------------------------------

static func _kf(tt: float, keys: Array) -> float:
	if tt <= keys[0][0]:
		return keys[0][1]
	for i in keys.size() - 1:
		if tt < keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(0.0, 1.0, (tt - keys[i][0]) / (keys[i + 1][0] - keys[i][0])))
	return keys[keys.size() - 1][1]


## Luun kierto hahmon avaruudessa: yaw pystyakselin ympäri (+ = vasemmalle), pitch (+ = taakse), roll (+ = vasemmalle).
static func _kaanna(ch: Node3D, bone: String, yaw: float, pitch: float, roll := 0.0) -> void:
	var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3(0, 0, 1), roll) * Quaternion(Vector3.RIGHT, pitch)
	if q.get_angle() < 0.0005:
		ch.set_override(bone, Vector3.UP, 0.0)
	else:
		ch.set_override(bone, q.get_axis(), q.get_angle())


func _koreografia(delta: float) -> void:
	var t := _vt
	var lyo := func(nimi: String, tavoite: float, kesto: float) -> void: _w[nimi] = move_toward(_w[nimi], tavoite, delta / kesto)
	lyo.call("noja", 1.0 if _vaihe == "nojaus" and t > 0.5 or _vaihe == "lahella" and t < 5.6 else 0.0, 1.4)
	lyo.call("suukko", 1.0 if _vaihe == "lahella" and t > 1.2 and t < 5.0 else 0.0, 1.8)
	lyo.call("lantio", 1.0 if _vaihe == "valinta" else 0.0, 0.7)
	lyo.call("reaktio", 1.0 if (_vaihe == "yla" and t > Y_ALKU + Kaarmetanssi.R_OFF) or _vaihe == "heitto" else 0.0, 0.35)
	var katse := B.yaw_to(-_f)
	match _vaihe:
		"sisaan":
			_kab.verho_auki(smoothstep(0.2, 1.2, t) * (1.0 - smoothstep(2.6, 3.8, t)))
			var a := _ovi_paikka()
			var mutka := Vector3(a.x, 0, _tuoli.position.z + 0.72)
			var e := _edessa()
			var u := clampf((t - 0.9) / 3.1, 0.0, 1.0)
			var ennen := _d.position
			_d.position = a.lerp(mutka, minf(u * 2.0, 1.0)).lerp(mutka.lerp(e, maxf(u * 2.0 - 1.0, 0.0)), smoothstep(0.3, 0.7, u))
			var dir := _d.position - ennen
			if u >= 1.0:
				_d.play("Idle", 0.35)
				_d.rotation.y = lerp_angle(_d.rotation.y, katse, minf(1.0, delta * 5.0))
			elif dir.length() > 0.0005:
				_d.rotation.y = lerp_angle(_d.rotation.y, B.yaw_to(dir), minf(1.0, delta * 7.0))
			if u <= 0.0:
				_d.play("Idle", 0.2)
			elif u < 1.0:
				_d.play("Walk_Formal", 0.25, 0.8)
			if t > 3.6:
				_sano("Make kiittää. Ja minä myös.")
		"tanssi":
			if t > 3.0:
				_sano("")
			_kab_pohja = lerp_angle(_kab_pohja, katse, minf(1.0, delta * 5.0))
			_d.position = _d.position.lerp(_edessa(), minf(1.0, delta * 4.0))
		"tuoli":
			_sano("")
			_kierros(t, delta)
		"nojaus", "lahella":
			_d.rotation.y = lerp_angle(_d.rotation.y, katse, minf(1.0, delta * 6.0))
		"yla", "heitto", "tupsut", "valinta":
			if _vaihe == "tupsut" and t > 1.5:
				_sano("")  # heiton "Sopii sulle." ei jää koko tupsuvaiheen ajaksi
			_d.rotation.y = lerp_angle(_d.rotation.y, katse, minf(1.0, delta * 5.0))
			if _w.noja <= 0.0:
				_d.position = _d.position.lerp(_edessa(), minf(1.0, delta * 4.0))
	if _vaihe == "heitto":
		_heitto(t)
	elif _vaihe == "lahella":
		_valoksi(lerpf(1.0, 0.39, smoothstep(0.5, 3.0, t)))  # tupsulamppu himmenee (0,9 -> 0,35)
		if t > 0.5 and not has_meta("hiljaa"):
			set_meta("hiljaa", true)
			Sfx.music_duck(-9.0, 2.0)
	# Lantion kahdeksikko: täysi tanssissa, pieni muualla. Hiusheitto kahdesti tanssin aikana.
	var hip: float = {"tanssi": 1.0, "valinta": 0.45, "yla": 0.3, "heitto": 0.25, "tupsut": 0.3}.get(_vaihe, 0.0) * minf(t / 1.2, 1.0)
	var noja: float = smoothstep(0.0, 1.0, _w.noja)
	if _vaihe == "tanssi":
		_tanssi(t, delta)
	elif noja > 0.0 or _vaihe in ["nojaus", "lahella"]:
		_nojaa(noja, delta)
	else:
		_d.clear_ik_chain("leg_l")
		_d.clear_ik_chain("leg_r")
		Tanssiliike.lantio(_d, _t, hip, Vector3.RIGHT)
		_kaanna(_d, "spine_03", 0.0, 0.0)
		var heitto := 0.0
		var vino := 0.0
		if _vaihe == "yla":  # katse olan yli kohti istujaa, kun yläosa lähtee
			vino = 0.12 * smoothstep(Y_ALKU + 2.6, Y_ALKU + 3.4, t)
		_kaanna(_d, "neck_01", 0.0, heitto * 0.55, vino * 0.4)
		_kaanna(_d, "Head", 0.0, heitto * 0.6 - 0.04, vino * 0.6)
		if _vaihe == "tupsut":
			_tupsuliike(t)
		_kadet(delta)


## Tanssivaihe (t vaiheen alusta): ohjelma_kabinetti tanssikeholla omassa tahdissa (KAB_BPM). Keho häivytetään sisään
## ja ulos (paino ja IK-ketjujen paino), ja vaiheen lopussa keho vapautetaan (_vaihda).
func _tanssi(t: float, delta: float) -> void:
	if _keho == null:
		_keho = Tanssikeho.new()
		_keho.setup(_d)
		_kab_pohja = _d.rotation.y
	var kesto: float = VAIHEET.tanssi[0]
	var fw := smoothstep(0.0, KAB_HAIVYTYS, t) * (1.0 - smoothstep(kesto - KAB_HAIVYTYS - 0.05, kesto - 0.05, t))
	_keho.paino = fw
	_keho.pohja_kierto = _kab_pohja
	_keho.aseta(L.soita(_keho, ohjelma_kabinetti(), t * KAB_BPM / 60.0), delta)
	for ketju: String in ["arm_l", "arm_r", "leg_l", "leg_r"]:
		_d.set_ik_weight(ketju, fw)


## Tanssivaiheen liike ja isku sen alusta (testit ja kuvat).
func tanssin_kohta() -> String:
	var o := ohjelma_kabinetti()
	var k := L.kohta(o, _vt * KAB_BPM / 60.0)
	return "%s %.1f" % [o[k[0]][3].nimi, k[1]]


## Kädet: selkänojalla (tuolin kierros), riisuminen ja heitto, vasen lanteella (valinta), muuten animaation mukaan
## (tanssivaiheessa tanssikeho, _tanssi).
func _kadet(_delta: float) -> void:
	if _vaihe == "tupsut":  # molemmat kämmenet lanteilla; oikea tulee heiton lepoasennosta
		var wr := smoothstep(0.0, 0.9, _vt)
		var lepo := _lepo_kasi("_r")
		for lr: String in ["_l", "_r"]:
			var kl := _lantio_kasi(lr)
			var w := 1.0 if lr == "_l" else wr
			_d.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, (lepo[0] as Vector3).lerp(kl[0], w) if lr == "_r" else kl[0],
				(lepo[1] as Vector3).lerp(kl[1], w) if lr == "_r" else kl[1])
			_d.set_ik_orient("arm" + lr, kl[2], w)
			_d.set_open_hand(lr, 0.8)
		return
	if _vaihe == "yla" and _vt >= Y_ALKU * 0.6:
		_aseta_kadet(_riisu_kadet(_vt - Y_ALKU))
		return
	if _vaihe == "heitto":
		_aseta_kadet(_heitto_kadet(_vt))
		return
	for lr: String in ["_l", "_r"]:
		if (lr == "_l" or _vaihe == "yla") and (_w.lantio > 0.0 or _vaihe == "yla"):
			# Vasen käsi lanteella (valinta); yläosan alussa molemmat kädet sivuilla nojauksen jäljiltä.
			if lr == "_l" and _vaihe != "yla":
				var kl := _lantio_kasi()
				var wl: float = smoothstep(0.0, 1.0, _w.lantio)
				var lepo := _lepo_kasi("_l")
				_d.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", (lepo[0] as Vector3).lerp(kl[0], wl), (lepo[1] as Vector3).lerp(kl[1], wl))
				_d.set_ik_orient("arm_l", kl[2], wl)
				_d.set_open_hand("_l", 0.8)
			else:
				var lepo := _lepo_kasi(lr)
				_d.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, lepo[0], lepo[1])
				_d.set_open_hand(lr, 0.75)
		elif not (lr == "_r" and _w.get("selkanoja", 0.0) > 0.0):
			_d.clear_ik_chain("arm" + lr)
			_d.set_open_hand(lr, 0.8)


func _aseta_kadet(r: Dictionary) -> void:
	_d.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", r.lt, r.lpole)
	_d.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", r.rt, r.rpole)
	_d.set_ik_orient("arm_l", r.lorient, r.low)
	_d.set_ik_orient("arm_r", r.rorient, r.row)
	_d.set_open_hand("_l", 0.6)
	_d.set_open_hand("_r", float(r.get("ro", 0.6)))


## Käsi sivulla nojauksen lepoasennossa (sama kuin _nojaa painolla 0): [kohde, kyynärpään suunta] hahmon avaruudessa.
func _lepo_kasi(lr: String) -> Array:
	var S := Vector3(-1.0 if lr == "_l" else 1.0, 0, 0)
	var olka: Vector3 = _d.bone_position("upperarm" + lr)
	var p := olka + S * 0.14 + Vector3(0, -0.4, -0.12)
	return [p, (olka + p) / 2.0 + S * 0.35 + Vector3(0, -0.05, 0.25)]


## Kämmen lanteella: [kohde, kyynärpään suunta, käden asento] hahmon avaruudessa (kämmen lannetta vasten ja hieman
## eteen päin, sormet alas, eteen ja keskelle päin, kyynärpää ulos ja taakse). Oikea on vasemman peilikuva
## (Pose.palm_basis kääntää vasemman). Parametrit haettu ilman nivelrajausta tupsuliikkeen shimmyssä ja lantion
## ympyrässä: ei ylityksiä kummallakaan kädellä. Kämmenen paikka on se, johon kehon läpimenokorjaus (Lapimenot) käden
## vie, ja vielä 3 mm ulompana lantion heilahduksen varalle: lantio ei ole symmetrinen (heilahdus vasemmalle), joten vasen
## on 46 mm ulompana ja 19 mm takana, oikea 12 mm ulompana ja 8 mm edempänä (mitattu LAPIMENOT_LOKI-ajosta). Muuten korjaus siirtäisi kättä joka ruudulla ja
## nivelrajaus kiertäisi kyynärpäätä perään.
func _lantio_kasi(lr := "_l") -> Array:
	var sx := -1.0 if lr == "_l" else 1.0
	var pel: Vector3 = _d.bone_position("pelvis")
	var p := pel + (Vector3(-0.246, 0.1, 0.009) if lr == "_l" else Vector3(0.212, 0.1, -0.018))
	# Ulompana olevalla vasemmalla kädellä kyynärpää enemmän ulos ja taakse ja sormet suoremmin alas (haettu uudelleen:
	# ranne taipui muuten 2–4° yli sivulle).
	var pole := Vector3(0.7 * sx, 0.15, 0.4) if lr == "_l" else Vector3(0.5 * sx, 0.15, 0.2)
	var sormet := Vector3(-0.05 * sx, -0.9, -0.35) if lr == "_l" else Vector3(-0.3 * sx, -0.85, -0.35)
	return [p, p + pole, Pose.palm_basis(_d, lr, sormet.normalized(), Vector3(-sx, 0, 0.35).normalized())]


## Tupsuliike (t vaiheen alusta) kuten lavalla (kaarmetanssi.gd _tupsu_tila ja _tassels): jaksot TUPSU_JAKSOT,
## tupsujen tavoitepyöritys ja pumppausavun yläraja (tupsut.gd spin_hz, assist_max), hartioiden shimmy samassa
## tahdissa ja lantion ympyrä samaan suuntaan pyöritettäessä (propelleissa vain sivuttain). Hahmon avaruudessa.
func _tupsuliike(t: float) -> void:
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sr := Vector3.RIGHT
	var acc := 0.0
	var mode := 0
	var t_in := t
	var dur := 1.0
	for bl: Array in TUPSU_JAKSOT:
		if t < acc + float(bl[0]):
			mode = int(bl[1])
			t_in = t - acc
			dur = float(bl[0])
			break
		acc += float(bl[0])
	tupsutila = mode
	var env := 0.0
	if mode != 0:
		env = smoothstep(0.0, 0.6, t_in) * (1.0 - smoothstep(dur - 0.5, dur, t_in))
	var T = _d.get("tupsut")
	if T != null:
		var hz: float = Kaarmetanssi.SPIN_HZ
		T.spin_hz = [hz, -hz] if mode == 1 else ([hz, hz] if mode == 2 else [0.0, 0.0])
		T.assist_max = Kaarmetanssi.ASSIST * env if mode != 0 else 0.0
	var k := minf(t / 1.2, 1.0) * 0.3
	var w := TAU / Tanssiliike.HIP_T
	var hx := sin(_t * w)
	var hz2 := sin(_t * w * 2.0)
	var pv := (F * 0.12 * hx + sr * 0.06 * hz2).normalized() * (0.14 * absf(hx) + 0.03) * k
	var wc := TAU / 1.6
	var circ := F * cos(_t * wc) + sr * sin(_t * wc) if mode != 1 else F * sin(_t * wc)
	pv += circ * 0.09 * minf(t / 0.8, 1.0)
	_d.set_override("pelvis", pv.normalized() if pv.length() > 1e-5 else U, pv.length())
	var sh := maxf(env, 0.25) * minf(t / 0.8, 1.0)
	var ws := TAU * Kaarmetanssi.SPIN_HZ
	var sm: Array = Kaarmetanssi.SHIMMY
	var q := Quaternion(U, float(sm[0]) * sh * sin(_t * ws)) * Quaternion(F, float(sm[1]) * sh * cos(_t * ws))
	_d.set_override("spine_03", q.get_axis().normalized() if q.get_angle() > 1e-5 else U, q.get_angle())
	_d.set_override("clavicle_l", F, float(sm[2]) * sh * sin(_t * ws))
	_d.set_override("clavicle_r", F, float(sm[2]) * sh * sin(_t * ws))


## Tupsut lepoon ja shimmyn ohitukset pois (vaiheen vaihto).
func _tupsut_lepo() -> void:
	tupsutila = -1
	if _d == null:
		return
	var T = _d.get("tupsut")
	if T != null:
		T.spin_hz = [0.0, 0.0]
		T.assist_max = 0.0
	_d.set_override("clavicle_l", Vector3(0, 0, -1), 0.0)
	_d.set_override("clavicle_r", Vector3(0, 0, -1), 0.0)


## Yläosan riisuminen (s = aika riisumisen alusta) kuten lavalla (kaarmetanssi.gd _strip_targets, aikataulu R_*): kädet
## sivukautta selän taakse solmulle (kämmenet selkää vasten, sormet selkärankaa kohti), solmun avaus, vasen käsi
## lanteelle ja oikea sivukautta rinnan eteen (yläosa irti), sitten sivulle pitämään yläosaa. Hahmon avaruudessa.
func _riisu_kadet(s: float) -> Dictionary:
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sh_l: Vector3 = _d.bone_position("upperarm_l")
	var sh_r: Vector3 = _d.bone_position("upperarm_r")
	var sr := Vector3(signf(sh_r.x - sh_l.x), 0, 0)
	var sl := -sr
	var kn: Array = Kaarmetanssi.solmu_nyt(_d, _knot)
	var kp: Vector3 = kn[0]
	var bn: Vector3 = kn[1]  # selästä ulos (≈ +Z)
	var lat := U.cross(bn).normalized() * sr.x  # oikealle selän tasossa
	var reach: Array = Kaarmetanssi.R_REACH
	var r_knot: float = Kaarmetanssi.R_KNOT
	var r_off: float = Kaarmetanssi.R_OFF
	var fid := 0.0
	var pull := 0.0
	if s > float(reach[1]):
		fid = 0.008 * sin((s - float(reach[1])) * TAU * 3.0) * (1.0 - smoothstep(r_knot - 0.4, r_knot, s))
		pull = 0.05 * smoothstep(2.1, r_knot, s)
	var gap := 0.03  # ranne selän pinnasta (kämmenen paksuus ja käden luun syvyys)
	var lback := kp - lat * (0.085 + pull) + bn * gap - U * 0.025 + U * fid
	var rback := kp + lat * (0.085 + pull) + bn * gap - U * 0.025 - U * fid
	var lside := sh_l + sl * 0.36 - U * 0.3 + bn * 0.05
	var rside := sh_r + sr * 0.36 - U * 0.3 + bn * 0.05
	var lpole_b := sh_l + sl * 0.45 + bn * 0.25 - U * 0.15
	var rpole_b := sh_r + sr * 0.45 + bn * 0.25 - U * 0.15
	var l0 := _lepo_kasi("_l")
	var r0 := _lepo_kasi("_r")
	var lt0: Vector3 = l0[0]
	var lp0: Vector3 = l0[1]
	var rt0: Vector3 = r0[0]
	var rp0: Vector3 = r0[1]
	var out := {"lt": lt0, "rt": rt0, "lpole": lp0, "rpole": rp0, "lorient": Basis(), "rorient": Basis(), "low": 0.0, "row": 0.0}
	# Kämmenet selkää vasten, sormet selkärankaa kohti ja hieman alas (sormet ylöspäin ranne taipui yli sivulle: 19° ylös
	# -26°, 45° ylös -48°).
	var lpalm := Pose.palm_basis(_d, "_l", (lat - U * 0.3).normalized(), -bn)
	var rsorm := (-lat - U * 0.3).normalized()
	var rpalm := Pose.palm_basis(_d, "_r", rsorm, (-bn).rotated(rsorm, KIERTO_R))
	var ss := func(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
	# Vasen: lepo -> sivu -> selkä, solmun jälkeen sivukautta lanteelle.
	if s < r_knot:
		var u: float = ss.call(float(reach[0]), float(reach[1]), s)
		out.lt = Kaarmetanssi._path([lt0, lside, lback], u)
		out.lpole = lp0.lerp(lpole_b, u) if u <= 0.0 or u >= 1.0 else out.lt + Kaarmetanssi._elbow_out(sl, bn, u)
		out.low = ss.call(float(reach[0]) + 0.5, float(reach[1]), s)
		out.lorient = lpalm
	else:
		var u: float = ss.call(r_knot, r_off + 0.5, s)
		var kl := _lantio_kasi()
		out.lt = Kaarmetanssi._path([lback, lside, kl[0]], u)
		# Kyynärpää sivukautta ulos ja lopussa liukuen lanteen asentoon (ei hyppyä viimeisellä ruudulla).
		out.lpole = lpole_b if u <= 0.0 else (out.lt + Kaarmetanssi._elbow_out(sl, bn, 1.0 - u)).lerp(kl[1], ss.call(0.6, 1.0, u))
		if u < 0.5:
			out.lorient = lpalm
			out.low = 1.0 - ss.call(r_knot, r_knot + 0.25, s)
		else:
			out.lorient = kl[2]
			out.low = ss.call(0.65, 1.0, u)
	# Oikea: kuten vasen solmulle, sitten sivukautta rinnan eteen (yläosa irti) ja sivulle pitämään.
	var front := sh_r + F * 0.34 - U * 0.2 + sl * 0.05
	var pito := _pito_paikka()
	var pole_front := sr * 0.4 - U * 0.3 + F * 0.05
	if s < r_knot:
		var u: float = ss.call(float(reach[0]), float(reach[1]), s)
		out.rt = Kaarmetanssi._path([rt0, rside, rback], u)
		out.rpole = rp0.lerp(rpole_b, u) if u <= 0.0 or u >= 1.0 else out.rt + Kaarmetanssi._elbow_out(sr, bn, u)
		out.row = ss.call(float(reach[0]) + 0.5, float(reach[1]), s)
		out.rorient = rpalm
	elif s < r_off:
		var u: float = ss.call(r_knot, r_off, s)
		out.rt = Kaarmetanssi._path([rback, rside, front], u)
		out.rpole = out.rt + (Kaarmetanssi._elbow_out(sr, bn, 1.0 - u) if u < 0.5 else Kaarmetanssi._elbow_out(sr, bn, 0.5).lerp(pole_front, (u - 0.5) * 2.0))
		out.row = 1.0 - ss.call(r_knot, r_knot + 0.25, s)
		out.rorient = rpalm
	else:
		var u: float = ss.call(r_off, r_off + Y_PITO, s)
		var keinu := Vector3(0.015 * sin(_t * 2.3), 0.01 * sin(_t * 1.7), 0.0) * u
		out.rt = front.lerp(pito, u) + keinu
		out.rpole = out.rt + pole_front.lerp(sr * 0.15 - U * 0.4 + Vector3(0, 0, 0.3), u)
		out.ro = 0.25  # sormet koukussa: yläosa sormien välissä
	_yla_irti(s)
	return out


## Oikea käsi sivulla yläosaa pitämässä (hahmon avaruus): käsivarsi ulos ja hieman eteen olan korkeuden alapuolella.
func _pito_paikka() -> Vector3:
	var sh_r: Vector3 = _d.bone_position("upperarm_r")
	return sh_r + Vector3(0.4, -0.12, -0.12)


## Riisumisen äänet ja yläosan irtoaminen (lavaesityksen kaava: R_CLOTH kankaan äänet, R_OFF yläosa käteen).
func _yla_irti(s: float) -> void:
	var cloth: Array = Kaarmetanssi.R_CLOTH
	var n: int = get_meta("cloth_i", 0)
	if n < cloth.size() and s >= float(cloth[n]):
		set_meta("cloth_i", n + 1)
		Sfx.play_on(_d, "cloth", -4.0)
		if n == 0:  # solmun hapuilu: kuusi pientä naksahdusta
			for i in 6:
				get_tree().create_timer(0.055 * i).timeout.connect(func() -> void: Sfx.play_on(_d, "rattle", -16.0, 1.6))
	if s >= Kaarmetanssi.R_OFF and _prop.state == Rekvisiitta.HIDDEN and _d.top_visible():
		if _d.set_top_visible(false):
			_prop.grab(_d.transform * _kasi_ote("_r"))
			Sfx.play_on(_d, "cloth", -3.0)
			Sfx.play_on(_p, "breath", -8.0, 1.25)  # istujalta henkäys
	if _prop.state == Rekvisiitta.HELD:
		_prop.hand = _d.transform * _kasi_ote("_r")


## Käden otekohta (kämmenen keskeltä sormien tyveen) hahmon avaruudessa.
func _kasi_ote(lr: String) -> Vector3:
	return _d.bone_position("hand" + lr).lerp(_d.bone_position("middle_01" + lr), 0.8)


## Heitto (t vaiheen alusta): yläosa sivulta pään yli, pyöritys, heittoliike istujaa kohti ja käsi alas. Vasen lanteella.
func _heitto_kadet(t: float) -> Dictionary:
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sh_l: Vector3 = _d.bone_position("upperarm_l")
	var sh_r: Vector3 = _d.bone_position("upperarm_r")
	var sr := Vector3(signf(sh_r.x - sh_l.x), 0, 0)
	var kl := _lantio_kasi()
	var out := {"lt": kl[0], "lpole": kl[1], "lorient": kl[2], "low": 1.0, "rorient": Basis(), "row": 0.0, "ro": 0.25}
	var pito := _pito_paikka()
	var over_c := sh_r + sr * 0.22 + U * 0.3 + F * 0.1  # käsi pään sivulla päälaen korkeudella, kyynärpää koukussa
	var spin_a := (t - H_YLI) * TAU * 1.5
	var over := over_c + (sr * cos(spin_a) + F * sin(spin_a)) * 0.045
	var top_p := sh_r + sr * 0.1 + U * 0.3 + F * 0.28
	var rel_p := sh_r + F * 0.4 + U * 0.08
	var low_p := sh_r + F * 0.36 - U * 0.24 + sr * 0.06
	var pole_side := sr * 0.15 - U * 0.4 + Vector3(0, 0, 0.3)
	var pole_front := sr * 0.4 - U * 0.3 + F * 0.05
	var pole_over := sr * 0.25 - F * 0.3 - U * 0.05
	if t < H_YLI:
		var u := smoothstep(0.0, H_YLI, t)
		out.rt = Kaarmetanssi._path([pito, pito.lerp(over_c, 0.5) + sr * 0.08 + F * 0.04, over], u)
		out.rpole = (out.rt as Vector3) + pole_side.lerp(pole_over, u)
	elif t < H_PYORI:
		out.rt = over
		out.rpole = over + pole_over
	elif t < H_HEITTO:
		var u := smoothstep(H_PYORI, H_HEITTO, t)
		out.rt = Kaarmetanssi._path([over, top_p, rel_p, low_p], u)
		out.rpole = (out.rt as Vector3) + pole_over.lerp(pole_front, smoothstep(0.3, 1.0, u))
	else:
		var u := smoothstep(H_HEITTO, H_PALUU, t)
		var lepo := _lepo_kasi("_r")
		out.rt = low_p.lerp(lepo[0], u)
		out.rpole = (low_p + pole_front).lerp(lepo[1], u)
		out.ro = lerpf(0.25, 0.75, u)
	return out


## Heiton kulku: yläosa kädessä, irrotus istujan päähän, kiinnitys pään luuhun ja repliikki.
func _heitto(t: float) -> void:
	if _prop.state == Rekvisiitta.HELD:
		_prop.hand = _d.transform * _kasi_ote("_r")
		if t >= H_IRTI:
			var k := _kruunu()
			_prop.release(k[0], H_LENTO, (k[0] as Vector3).y + 0.01)
			Sfx.play_on(_d, "whoosh", -4.0)
	elif _prop.state == Rekvisiitta.FLYING:
		if _prop.flight_time() >= H_LENTO - 0.02:
			_kiinnita_hattu()
			_laskeutui = t
			Sfx.play_on(_p, "cloth", -2.0, 1.2)
	elif _prop.state == Rekvisiitta.LANDED:
		_kiinnita_hattu()
		_laskeutui = t
	if _laskeutui >= 0.0 and t - _laskeutui > 0.5:
		_sano("Sopii sulle.")


## Istujan pään päällimmäinen kohta (hiukset mukana) baarin avaruudessa ja yläosan paikka pään luun avaruudessa: kupit
## pään päällä kupera puoli ylös, niskanauhat taaksepäin ja hieman vinossa. [kohta, paikallinen muunnos].
func _kruunu() -> Array:
	var sk: Skeleton3D = _p.skeleton
	var hi := sk.find_bone("Head")
	var M: Transform3D = _p.model.transform * sk.transform  # luuranko -> hahmo
	var H: Transform3D = M * sk.get_bone_global_pose(hi)  # pään luu hahmon avaruudessa
	var Uh: Vector3 = (_p.bone_delta("Head") * Vector3.UP).normalized()
	var Fh: Vector3 = (_p.bone_delta("Head") * Vector3(0, 0, -1)).normalized()
	var Rh := Fh.cross(Uh).normalized()
	var hp: Vector3 = H.origin
	var paras := -INF
	var kr := hp + Uh * 0.2
	for q in Pose.limb_points(_p, _p, ["Head"], 0):
		var d := (q - hp).dot(Uh)
		if d > paras:
			paras = d
			kr = q
	kr = hp + Uh * paras + Fh * 0.015  # päälaen keskeltä hieman eteen
	var kanta := Basis(-Rh, -Fh, Uh).rotated(Fh, 0.22)  # rekvisiitan X, Y (niskanauhat) ja Z (kupera puoli)
	var xf := Transform3D(kanta, kr + Uh * 0.004)
	return [_p.transform * kr, H.affine_inverse() * xf]


## Yläosa kiinni istujan pään luuhun (BoneAttachment3D): pysyy päässä, kun pää kääntyy.
func _kiinnita_hattu() -> void:
	if _prop.state == Rekvisiitta.PINNED:
		return
	var k := _kruunu()
	_hattu = k[1]
	_prop.pin()
	_hattu_ba = BoneAttachment3D.new()
	_hattu_ba.bone_name = "Head"
	_p.skeleton.add_child(_hattu_ba)
	_prop.get_parent().remove_child(_prop)
	_hattu_ba.add_child(_prop)
	# BoneAttachment3D:n maailmanmuunnos on luuranko * pään luu = hahmo * (M * H), joten _hattu (pään luun avaruudessa
	# hahmon mittakaavassa, _kruunu) on suoraan lapsen paikallinen muunnos.
	_prop.transform = _hattu


## Kierros tuolin ympäri, tuoli oikealla puolella: ellipsi, jonka takaosa mahtuu tuolin ja seinän väliin. Takana oikea
## kämmen liukuu selkänojan yläreunaa pitkin.
func _kierros(t: float, delta: float) -> void:
	var kesto: float = VAIHEET.tuoli[0] - 1.6
	var u := smoothstep(0.0, 1.0, clampf(t / kesto, 0.0, 1.0)) * 0.5 + clampf(t / kesto, 0.0, 1.0) * 0.5
	var phi := u * TAU
	var c := cos(phi)
	var pos := _tuoli.position + _f * c * (KIERTO.x if c > 0.0 else KIERTO.y) + Vector3(0, 0, -1) * sin(phi) * KIERTO.z
	pos = pos.lerp(_edessa(), smoothstep(0.92, 1.0, u))
	var ennen := _d.position
	_d.position = _d.position.lerp(pos, 1.0 if t > 0.4 else t / 0.4)
	var dir := _d.position - ennen
	if u < 0.985:
		if dir.length() < 0.0005:  # testi on pysäyttänyt ajan
			dir = -_d.basis.z
		_d.rotation.y = lerp_angle(_d.rotation.y, B.yaw_to(dir), minf(1.0, delta * 6.0))
		_d.play("Walk_Formal", 0.3, clampf(_d.position.distance_to(ennen) / maxf(delta, 0.001) / 1.15, 0.45, 1.0))
	else:
		_d.rotation.y = lerp_angle(_d.rotation.y, B.yaw_to(-_f), minf(1.0, delta * 5.0))
		_d.play("Idle", 0.4)
	# Selkänojan yläreuna tuolin avaruudessa (kalusteet.gd nojatuoli: yläpuu). Kämmen yläpuulla 12 cm oikean olan
	# edellä kävelysuunnassa: kohde pysyy olan edessä myös kulmissa, joissa tanssija kääntyy (muuten käsi jäisi
	# vartalon taakse ja kyynärpää yli rajan). Käsi on yläpuulla vain, kun se kohta on yläpuun matkalla.
	var inv_t := _tuoli.transform.affine_inverse()
	var q := inv_t * _d.position
	var olka_k: Vector3 = inv_t * (_d.transform * _d.bone_position("upperarm_r"))
	var eteen_k: Vector3 = inv_t.basis * (_d.basis * Vector3(0, 0, -1))
	var px := olka_k.x + eteen_k.x * 0.12
	var lahella := q.z < -0.55 and absf(px) < 0.36  # yläpuu on 0,72 m leveä
	_w["selkanoja"] = move_toward(_w.get("selkanoja", 0.0), 1.0 if lahella else 0.0, delta / 0.45)
	var w: float = smoothstep(0.0, 1.0, _w.selkanoja)
	if w > 0.0:
		var reuna := selkanoja(clampf(px, -0.33, 0.33))
		var inv := _d.transform.affine_inverse()
		# Ranne 6 cm yläpuun yläpinnan yllä ja korkeus säädetään mitatusta kämmenen raosta (_kammen_korkeus).
		var kohde: Vector3 = inv * (reuna + Vector3.UP * (0.06 + float(_w.get("dy_selka", 0.0))))
		var lepo := _lepo_kasi("_r")
		var kp: Vector3 = (lepo[0] as Vector3).lerp(kohde, w)
		# Kyynärpää lepoasennon suunnasta (ulos ja taakse) ulos olan korkeudelle, kun kämmen on yläpuulla.
		_d.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kp, (lepo[1] as Vector3).lerp(Vector3(0.6, 1.0, 0.2), w))
		var eteen: Vector3 = inv.basis * (_tuoli.basis * Vector3(0, 0, 1))
		var sormet := (Vector3(0, 0, -1) + Vector3(eteen.x, 0, eteen.z).normalized() * 0.5).normalized()  # kävelysuuntaan
		_d.set_ik_orient("arm_r", Pose.palm_basis(_d, "_r", sormet, Vector3.DOWN), w)
		_d.set_open_hand("_r", 0.7 * w)
		if w > 0.95:
			_kammen_korkeus("dy_selka", func() -> float: return ylapuu_rako(Pose.limb_points(_d, _tuoli, kasi_luut(_d, "_r"))))


## Kämmenen korkeuden säätö pinnan mukaan: joka KORJ_VALI. ruutu mitataan käden verkosta rako (mm, mittaa) ja kohdetta
## siirretään kohti tavoiteväliä RAKO_T. Asento ja sormien koukku ovat vakiot, joten korjaus pysyy lähes samana; se
## kattaa kämmenen paksuuden ja vasemman ja oikean erot. Headlessissa ei verkkoa (INF): ei korjausta.
func _kammen_korkeus(avain: String, mittaa: Callable) -> void:
	if Engine.get_process_frames() % KORJ_VALI != 0:
		return
	var rk: float = mittaa.call()
	if rk == INF:
		return
	_w[avain] = clampf(float(_w.get(avain, 0.0)) + (RAKO_T - rk / 1000.0) * 0.7, -0.07, 0.08)


## Kämmenen rako nojatuolin yläpuun yläpintaan (mm, tuolin avaruus; kalusteet.gd nojatuoli): pienin korkeus yläpinnasta
## pisteille, jotka ovat yläpuun paksuuden ja leveyden sisällä. Negatiivinen = sisällä. INF = ei pisteitä.
static func ylapuu_rako(pts: PackedVector3Array) -> float:
	var t := Kalusteet.NT_KALLISTUS
	var lean := Vector3(0, cos(t), -sin(t))
	var n := Vector3(0, sin(t), cos(t))
	var taso := func(y: float, syv: float) -> Vector3:
		var p0 := Vector3(0, Kalusteet.NT_ISTUIN, Kalusteet.NT_TASO_Z) - n * syv
		return p0 + lean * ((y - p0.y) / cos(t))
	var y_ala := Kalusteet.NT_ISTUIN + Kalusteet.NT_RAKO
	var y_yla: float = ((taso.call(y_ala, 0.0) as Vector3) + lean * Kalusteet.NT_TYYNY_H).y
	var c: Vector3 = taso.call(y_yla + 0.02, Kalusteet.NT_PAKSUUS * 0.55)
	var m := INF
	for q0 in pts:
		var q: Vector3 = q0 - c
		if absf(q.x) < 0.36 and absf(q.dot(n)) < 0.03:
			m = minf(m, q.dot(lean) - 0.025)
	return m * 1000.0


## Kämmenen rako käsinojan yläpintaan (mm, tuolin avaruus): pisteet käsinojan ja sen pyöreän etupään päällä; reunan yli
## taipuneet sormet käsinojan alla ohitetaan (läpimenot: Asento.solids). INF = ei pisteitä.
static func kasinoja_rako(pts: PackedVector3Array, sx: float) -> float:
	var kn_y := Kalusteet.NT_ISTUIN + Kalusteet.NT_KASINOJA
	var etu := Kalusteet.NT_ETU + 0.04
	var m := INF
	for q in pts:
		var dx := absf(q.x - 0.33 * sx)
		if q.y < kn_y - 0.034:
			continue
		if (dx < 0.0315 and q.z < etu and q.z > etu - 0.5) or Vector2(dx, q.z - etu).length() < 0.0315:
			m = minf(m, q.y - kn_y)
	return m * 1000.0


## Käden ja sormien luut (kämmenen pinta).
static func kasi_luut(ch: Node3D, lr: String) -> Array:
	var out := []
	var sk: Skeleton3D = ch.skeleton
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i)
		if bn.ends_with(lr) and (bn.begins_with("hand") or Mpfb.LEAF_FINGERS.any(func(f: String) -> bool: return bn.begins_with(f))):
			out.append(bn)
	return out


## Selkänojan yläreunan piste (baarin avaruus) tuolin sivusuunnassa x.
func selkanoja(x: float) -> Vector3:
	var n := Vector3(0, sin(Kalusteet.NT_KALLISTUS), cos(Kalusteet.NT_KALLISTUS))
	var p0 := Vector3(0, Kalusteet.NT_ISTUIN, Kalusteet.NT_TASO_Z) - n * Kalusteet.NT_PAKSUUS * 0.55
	var yy := Kalusteet.NT_ISTUIN + Kalusteet.NT_RAKO + Kalusteet.NT_TYYNY_H * cos(Kalusteet.NT_KALLISTUS) + 0.02
	var z := p0.z - (yy - p0.y) * tan(Kalusteet.NT_KALLISTUS)
	return _tuoli.transform * Vector3(x, yy + 0.026, z)


## Käsinojan ote tuolin puolella sx (paikallinen x:n etumerkki), baarin avaruus.
func kasinoja(sx: float) -> Vector3:
	return _tuoli.transform * Vector3(0.33 * sx, Kalusteet.NT_ISTUIN + Kalusteet.NT_KASINOJA, Kalusteet.NT_ETU - 0.07)


## Kumarrus tuolin edessä: jalat paikallaan, lantio taittuu, kämmenet käsinojilla, katse istujaan. suukko: vartalo siirtyy
## niin, että huulet ovat posken vieressä (_etsi_poski).
func _nojaa(w: float, delta: float) -> void:
	var sk: float = smoothstep(0.0, 1.0, _w.suukko)
	_kaanna(_d, "pelvis", 0.0, -0.58 * w)
	_kaanna(_d, "spine_01", 0.0, -0.2 * w)
	_kaanna(_d, "spine_02", 0.0, -0.16 * w)
	_kaanna(_d, "spine_03", -0.12 * sk, -0.06 * w)
	_kaanna(_d, "neck_01", -0.36 * sk, (0.42 + 0.05 * sk) * w)  # suukko: kasvot pystyyn ja oikealle poskea kohti
	_kaanna(_d, "Head", -0.42 * sk, (0.46 + 0.05 * sk) * w)
	# Vartalo: lantio taaksepäin tasapainoon, polvet hieman koukkuun; suukossa kohti poskea.
	if sk > 0.0 and _poski != Vector3.ZERO:
		var ero: Vector3 = _poski_nyt() - _suu_nyt()
		_juuri += ero * minf(1.0, delta * 3.5) * sk
		_juuri = _juuri.limit_length(0.5)
	else:
		_juuri = _juuri.lerp(Vector3.ZERO, minf(1.0, delta * 2.5))
	var pohja := _edessa().lerp(_tuoli.position + _f * (NOJA_Z + 0.1), w) - Vector3.UP * 0.14 * w
	_d.position = pohja + _juuri
	var inv := _d.transform.affine_inverse()
	var nojaa_yha := _vaihe == "nojaus" or (_vaihe == "lahella" and _vt < 5.6)  # muuten nojaus purkautuu
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var S := Vector3(sx, 0, 0)
		# Askel leveämpään haaraan: ensin oikea, sitten vasen jalka nousee ja siirtyy.
		var au := smoothstep(0.0, 1.0, clampf(w * 2.0 - (0.0 if lr == "_r" else 0.9), 0.0, 1.0))
		var jalka: Vector3 = (_jalat[lr][0] as Vector3).lerp(_jalat[lr][1], au) + Vector3.UP * (Pose.FOOT_H + _d.shoe_sole + 0.05 * sin(au * PI))
		var jk: Vector3 = inv * jalka
		_d.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, jk, jk + Vector3(sx * 0.25, 0.45, -0.6))
		var zc := _f  # jalkapohja lattiassa, varpaat istujaan päin
		var want := Basis(Vector3.UP.cross(zc).normalized(), Vector3.UP, zc)
		# Jalkaterän asento tulee täysin voimaan vasta askeleen jälkeen (alussa ja lopussa animaation asento: nilkka ei
		# kierry yli, kun jalka on vielä lantion alla).
		# Suukossa vartalo siirtyy poskea kohti jalkojen pysyessä paikallaan: nilkka saa kiertyä hieman animaation mukaan.
		var ow := smoothstep(0.0, 1.0, au) * (1.0 if nojaa_yha else smoothstep(0.55, 1.0, w)) * lerpf(1.0, 0.6, sk)
		_d.set_ik_orient("leg" + lr, _d.transform.basis.orthonormalized().inverse() * want * Contact.foot_basis(_d, lr, true), ow)
		var g := kasinoja(sx)  # tanssijan oikea = tuolin +X (kasvotusten)
		if lr == "_r" and sk > 0.0:  # suukossa oikea käsi istujan olkapäälle: käsinoja jää liian kauas
			var ol: Vector3 = _p.transform * _p.bone_position("upperarm_l") + _f * 0.03 + Vector3.UP * 0.065
			g = g.lerp(ol, sk) + Vector3.UP * 0.12 * sin(sk * PI)
		# Ranne 4,5 cm käsinojan yllä ja korkeus mitatusta kämmenen raosta (_kammen_korkeus); kyynärpää ulos ja taakse,
		# sormet tuolin selkää kohti ja ulospäin (haettu ilman nivelrajausta: ei ylityksiä).
		var olka_ote := lr == "_r" and sk > 0.0
		var kohde: Vector3 = inv * (g + Vector3.UP * (0.045 + (0.0 if olka_ote else float(_w.get("dy" + lr, 0.0)))))
		var olka: Vector3 = _d.bone_position("upperarm" + lr)
		var ran := olka + S * 0.14 + Vector3(0, -0.4, -0.12)
		var p := ran.lerp(kohde, smoothstep(0.15, 1.0, w))
		var pz := lerpf(0.4, 0.6, sk) if olka_ote else 0.4  # olkaotteessa kyynärpää enemmän taakse (olkavarren kierto)
		_d.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p, (olka + p) / 2.0 + S * 0.25 + Vector3(0, 0, pz))
		# Olkaotteessa sormet enemmän olan yli taakse (käsinojan suunnalla ranne taipui sivulle rajan yli).
		var ulos := lerpf(0.6, 0.3, sk) if olka_ote else 0.6
		_d.set_ik_orient("arm" + lr, Pose.palm_basis(_d, lr, inv.basis * (-_f + _s * sx * ulos), Vector3.DOWN), smoothstep(0.2, 0.9, w))
		_d.set_open_hand(lr, 0.75 * w)
		if w > 0.95 and not olka_ote:
			_kammen_korkeus("dy" + lr, func() -> float: return kasinoja_rako(Pose.limb_points(_d, _tuoli, kasi_luut(_d, lr)), sx))
	if w <= 0.0:
		_d.clear_ik_chain("leg_l")
		_d.clear_ik_chain("leg_r")


## Huulten piste pään luun avaruudessa verkosta: kasvojen etummainen piste suun korkeudella.
func _mittaa_suu() -> void:
	var sk: Skeleton3D = _d.skeleton
	var hb := sk.get_bone_global_pose(sk.find_bone("Head"))
	var to_ch: Transform3D = _d.model.transform * sk.transform
	var hd: Vector3 = to_ch * hb.origin
	var pts := Pose.limb_points(_d, _d, ["Head"], 1)
	var best := hd + Vector3(0, 0.03, -0.1)
	var bz := INF
	for q in pts:
		if absf(q.x - hd.x) < 0.015 and q.y > hd.y - 0.005 and q.y < hd.y + 0.03 and q.z < bz:
			bz = q.z
			best = q
	_suu = (to_ch * hb).affine_inverse() * best
	# Etusuunta huulista: huulet ovat pään luun (kallon tyvi) edessä, joten luun avaruudessa huulten vaakasuunta on eteen
	# (luun y = ylös). Ei hahmon -Z:sta, joka käännettiin väärin päin mallin kierron takia (V-654).
	_suu_eteen = Vector3(_suu.x, 0.0, _suu.z).normalized()


func _suu_nyt() -> Vector3:
	var sk: Skeleton3D = _d.skeleton
	var hx: Transform3D = _d.transform * (_d.model.transform * sk.transform) * sk.get_bone_global_pose(sk.find_bone("Head"))
	var p: Vector3 = hx * _suu
	if _d.ilmeet != null:
		p += (hx.basis * _suu_eteen).normalized() * PUSU_ULKONEMA * _d.ilmeet.arvo("suu_torvi")
	return p


## Istujan oikea poski: pinnan uloin piste suun korkeudella, 14 mm irti. Talteen pään kehyksessä, koska istuja kääntää
## päätään.
func _etsi_poski() -> void:
	var pts := Pose.limb_points(_p, _p, ["Head"], 1)
	var hd: Vector3 = _p.bone_position("Head")
	var inv: Basis = _p.bone_delta("Head").inverse()
	var suunta := Vector3(0.85, 0, -0.55).normalized()  # hahmon avaruus: oikealle eteen
	_poski = Vector3.UP * 0.05 + suunta * 0.09
	var bd := -INF
	for q0 in pts:
		var q := inv * (q0 - hd)
		if q.y > 0.02 and q.y < 0.06:
			var d := q.dot(suunta)
			if d > bd:
				bd = d
				_poski = q
	_poski += suunta * 0.014


func _poski_nyt() -> Vector3:
	return _p.transform * (_p.bone_position("Head") + _p.bone_delta("Head") * _poski)


## Istujan pää seuraa tanssijaa kaulan rajoissa. Reaktio (yläosa lähtee, heitto): pää taaksepäin, ja kun yläosa osuu
## päähän, pää kallistuu sivulle (komediallinen tahti).
func _istujan_katse(delta: float) -> void:
	var kohde: Vector3 = _d.transform * _d.bone_position("Head") + Vector3.UP * 0.06
	var oma: Vector3 = _p.bone_position("Head") + Vector3.UP * 0.08
	var d := _p.transform.affine_inverse() * kohde - oma
	var yaw := clampf(atan2(-d.x, -d.z), -1.0, 1.0)
	var pitch := clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.2, -0.35, 0.25)  # nojatuolissa selkä on jo takakenossa
	if absf(atan2(-d.x, -d.z)) > 1.9:  # tanssija selän takana: katse eteen
		yaw = 0.0
		pitch = -0.15
	var sk: float = _w.suukko
	yaw = lerpf(yaw, 0.0, sk)
	pitch = lerpf(pitch, 0.02, sk)
	var rk: float = smoothstep(0.0, 1.0, _w.reaktio)
	pitch += 0.14 * rk
	var roll := 0.0
	if _vaihe == "heitto" and _laskeutui >= 0.0:
		roll = _kf(_vt - _laskeutui, [[0.0, 0.0], [0.2, 0.26], [0.6, 0.16], [1.0, 0.2]])
	elif _vaihe in ["lahella", "valinta"] and _prop.state == Rekvisiitta.PINNED:
		roll = 0.2 * (1.0 - smoothstep(0.0, 1.5, _vt)) if _vaihe == "lahella" else 0.0
	var k := minf(1.0, delta * 3.0)
	_w["py"] = lerpf(_w.get("py", 0.0), yaw, k)
	_w["pp"] = lerpf(_w.get("pp", 0.0), pitch, k)
	_w["pr"] = lerpf(_w.get("pr", 0.0), roll, minf(1.0, delta * 8.0))
	_kaanna(_p, "neck_01", _w.py * 0.45, _w.pp * 0.4, _w.pr * 0.4)
	_kaanna(_p, "Head", _w.py * 0.5, _w.pp * 0.5, _w.pr * 0.6)


# --- Kamera ------------------------------------------------------------------------

## Kuvan avain: vaihe ja heiton reaktiokuva.
func _kuva_avain() -> String:
	if _vaihe == "heitto" and _laskeutui >= 0.0:
		return "reaktio"
	return _vaihe


## Kuvakulma: ehdokaspaikoista valitaan laskemalla (unproject_position) se, jossa kuvan pisteet pysyvät palkkien välissä ja
## täyttävät kuvan. Kamera pysyy kabinetin sisällä. Yläosasta lähtien kuva vaihtuu leikkauksella (ajo kulkisi
## sallittujen kuvien välistä), ja ehdokkaat täyttävät sisältöehdon (_etsi_kuva).
func _kamera(delta: float, heti := false) -> void:
	var avain := _kuva_avain()
	if heti or _w.get("kvaihe", "") != avain:
		_w["kvaihe"] = avain
		_etsi_kuva()
		if heti or _vaihe in ["tuoli", "nojaus", "valinta"] or _yla_pois_kuvassa():  # leikkaus, muuten ajo
			_eye = _w.eye
			_look = _w.look
			_cam.fov = _w.fov
	var k := 1.0 - exp(-delta * 0.9)
	if _yla_pois_kuvassa():
		k = 1.0 - exp(-delta * 6.0)  # sama kuva: vain pieni seuranta
	_eye = _eye.lerp(_w.eye, k)
	_look = _look.lerp(_w.look, k)
	_cam.fov = lerpf(_cam.fov, _w.fov, k)
	_cam.look_at_from_position(kb.to_global(_eye), kb.to_global(_look), Vector3.UP)


## Piste kabinetin sisällä vähintään SEINA:n päässä seinistä (baarin avaruus).
func _seinista(p: Vector3) -> Vector3:
	var a := Kabinetti.ALUE
	return Vector3(clampf(p.x, a.position.x + SEINA, a.end.x - SEINA), clampf(p.y, 0.4, Kabinetti.SEINA_H - 0.2), clampf(p.z, a.position.y + SEINA, a.end.y - SEINA))


## Ehdokkaat tanssijan takaa, kun hän seisoo tuolin edessä istujaan päin (_edessa): sivulle olan yli, eri etäisyyksiltä
## ja korkeuksilta (baarin avaruus). Vaiheen alussa tanssija voi vielä olla kumarassa: siksi seisomapaikasta.
func _takaa(etaisyys: Array, sivut: Array, korkeudet: Array) -> Array:
	var df := -_f
	var dr := df.cross(Vector3.UP).normalized()
	var e0 := _edessa()
	var out := []
	for e: float in etaisyys:
		for s: float in sivut:
			for h: float in korkeudet:
				var p := Vector3(e0.x, h, e0.z) - df * e + dr * s
				if p.is_equal_approx(_seinista(p)):
					out.append(p)
	return out


func _etsi_kuva() -> void:
	var e := _edessa()
	var ist: Vector3 = _p.transform * _p.bone_position("Head")
	var U := Vector3.UP
	var dh := e + U * _paa_y  # tanssijan pää seistessä tuolin edessä
	var dr := (-_f).cross(U).normalized()  # tanssijan oikea, kun hän katsoo istujaan
	var pisteet := []  # näytettävä alue
	var ehdokkaat := []  # silmän paikat
	var peitot := []  # [lähempi, kauempi, vähimmäisväli ruudun korkeudesta]: lähempi ei saa peittää kauempaa
	var fov := 58.0
	var grid := func(xs: Array, zs: Array, hs: Array) -> void:
		for x: float in xs:
			for z: float in zs:
				for h: float in hs:
					ehdokkaat.append(Vector3(x, h, z))
	match _kuva_avain():
		"sisaan":  # koko vartalo ovelta tuolin eteen, istujan olan takaa
			pisteet = [e + U * 0.02, e + U * 1.72, Vector3(e.x, 1.7, e.z + 1.0)]
			grid.call([6.9, 7.05, 7.19], [-2.45, -2.3, -4.1, -4.3], [1.8, 1.95])
			fov = 66.0
		"tanssi":  # puolikuva istujan olan yli
			pisteet = [e + U * 0.72, e + U * 2.02, ist + U * 0.18]
			grid.call([6.75, 6.95, 7.15], [-2.75, -2.6, -2.45], [1.35, 1.5, 1.65])
		"tuoli":  # molemmat näkyvät koko kierroksen ajan
			pisteet = [_tuoli.position + U * 0.1, _tuoli.position - _f * KIERTO.y + U * 1.72, _tuoli.position + Vector3(0, 1.7, KIERTO.z),
				_tuoli.position + Vector3(0, 1.7, -KIERTO.z), ist + U * 0.2]
			grid.call([4.28, 4.4, 4.55], [-2.35, -2.55, -3.3], [1.35, 1.5, 1.65])
			fov = 62.0
		"nojaus":  # sivulta: kasvot vastakkain ja kädet käsinojilla
			pisteet = [ist + U * 0.22, e + U * 1.15, kasinoja(1.0) - U * 0.05, e + U * 0.75]
			grid.call([5.0, 5.25, 5.5, 5.75], [-2.27, -2.35], [1.05, 1.2, 1.35])
		"yla", "heitto":  # edestä istujan olan yli: riisuminen ja yläosa kädessä tai pään yllä
			pisteet = [e + U * 0.7, dh + U * 0.2, ist + U * 0.16, e + U * 1.3 + dr * 0.55]
			if _vaihe == "heitto":
				pisteet.append(dh + U * 0.5 + dr * 0.15)
			grid.call([6.75, 6.95, 7.15], [-2.75, -2.6, -2.45, -3.95, -4.1], [1.35, 1.5, 1.65])
			peitot = [[ist, e + U * 1.3, 0.14]]
			fov = 56.0
		"tupsut":  # istujan silmistä vähän sivuun: vartalo vyötäröltä leukaan, tupsut isoina
			pisteet = [e + U * 0.95, dh + U * 0.02, e + U * 1.32 + dr * 0.24, e + U * 1.32 - dr * 0.24]
			for d: float in [0.12, 0.25, 0.38]:
				for s: float in [-0.32, -0.2, 0.2, 0.32]:
					for h: float in [-0.04, 0.04]:
						ehdokkaat.append(ist + _f * d + _s * s + U * h)
			fov = 42.0
		"reaktio":  # istujan kasvot läheltä: yläosa päässä
			var sv := _s
			pisteet = [ist + U * 0.3, ist - U * 0.2, ist + sv * 0.2, ist - sv * 0.2]
			for d: float in [0.5, 0.65]:
				for s: float in [-0.3, -0.15, 0.15, 0.3]:
					for h: float in [0.0, 0.08]:
						ehdokkaat.append(ist + _f * d + sv * s + U * h)
			fov = 46.0
		"lahella":  # sivulta tanssijan puolelta: kasvot vierekkäin ja suukko poskelle; varalla ylhäältä tanssijan takaa
			var po := _poski_nyt()
			var sp := signf((po - ist).dot(_s))  # tanssijan pää on istujan tällä puolella
			sp = sp if sp != 0.0 else 1.0
			pisteet = [ist + U * 0.17, ist - U * 0.1, po + _f * 0.14 + U * 0.06, ist - _s * sp * 0.1]
			for d: float in [0.45, 0.55, 0.65]:
				for ee: float in [0.05, 0.15, 0.28]:
					for h: float in [0.04, 0.1, 0.16]:
						ehdokkaat.append(ist + _s * sp * d + _f * ee + U * h)
			for ee: float in [0.35, 0.5]:
				ehdokkaat.append(ist + _f * ee + U * 0.55)
			peitot = [[_d.transform * _d.bone_position("Head"), ist, 0.1]]
			fov = 40.0
		_:  # valinta: edestä istujan olan yli, tanssija lantio kallellaan
			pisteet = [e + U * 0.55, dh + U * 0.2, ist + U * 0.16, e + U * 1.2 + dr * 0.35]
			grid.call([6.75, 6.95, 7.15], [-2.75, -2.6, -2.45, -3.95, -4.1], [1.35, 1.5, 1.65])
			peitot = [[ist, e + U * 1.3, 0.14]]
			fov = 56.0
	var vp := get_viewport().get_visible_rect().size
	_cam.fov = fov
	var paras := INF
	var keski := Vector3.ZERO
	for q: Vector3 in pisteet:
		keski += q / pisteet.size()
	_w["eye"] = ehdokkaat[0] if not ehdokkaat.is_empty() else _seinista(ist + _f * 0.8 + U * 0.3)
	_w["look"] = keski
	for c: Vector3 in ehdokkaat:
		var eye := _seinista(c)
		if not eye.is_equal_approx(c):
			continue
		for li in 5:
			var look := keski + U * (li - 2) * 0.1
			_cam.look_at_from_position(kb.to_global(eye), kb.to_global(look), U)
			var lo := Vector2(INF, INF)
			var hi := -lo
			var virhe := 0.0
			for q: Vector3 in pisteet:
				if _cam.is_position_behind(kb.to_global(q)):
					virhe += 5.0
					continue
				var s := _cam.unproject_position(kb.to_global(q)) / vp
				lo = lo.min(s)
				hi = hi.max(s)
			virhe += 5.0 * (maxf(0.0, 0.15 - lo.y) + maxf(0.0, hi.y - 0.85) + maxf(0.0, 0.06 - lo.x) + maxf(0.0, hi.x - 0.94))
			virhe += absf((hi.y - lo.y) - 0.68) + 0.6 * absf((lo.x + hi.x) / 2.0 - 0.5) + 0.6 * absf((lo.y + hi.y) / 2.0 - 0.5)
			for pr: Array in peitot:
				var a: Vector3 = kb.to_global(pr[0])
				var b: Vector3 = kb.to_global(pr[1])
				if _cam.is_position_behind(a) or _cam.is_position_behind(b):
					continue
				var dd := (_cam.unproject_position(a) - _cam.unproject_position(b)).length() / vp.y
				if dd < float(pr[2]):
					virhe += 4.0 * (float(pr[2]) - dd)
			if virhe < paras:
				paras = virhe
				_w["eye"] = eye
				_w["look"] = look
	_w["fov"] = fov
	_w["virhe"] = paras
