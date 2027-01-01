extends "res://scripts/kasipeli.gd"
## Perhonsidonta Linnanvirran rannalla (#109 idea 3): pelaaja istuu perhokalastajien pöydässä ja sitoo perhon omin käsin sidontapuristimessa.
## Peli on pöydän (kajaani.gd _build_perho) vieressä tarkalla näyttämöllä (tarkka_nayttamo.gd): origo pöytälevyn yläpinnan keskellä, +Z sitojaan, -Z joelle. Vaiheet:
##   "istuu"     – pöytään istuminen, Reijo ja joki näkyvissä.
##   "valinta"   – W/S rivi, A/D vaihtoehto, E sitomaan. Sulka ratkaisee perhon tyypin: kukon niskasulka = kuivaperho (harjus nousee
##                 pintaan), riikinkukon kehrä = nymfi (taimen pohjassa), marabou = streameri (iso taimen). Koukun pitää sopia tyyppiin.
##   "kiinnitys" – koukku leukoihin, takamutteri kiinni ja rullapidin käteen (itsestään).
##   "pohja"     – lankapidin keinuu varren yli: E ylhäällä (vihreä kaari) kiertää kolme tiukkaa kierrosta, muualla löysiä. WRAPS kertaa.
##   "pyrsto"    – pyrstö kiinni ja lanka eteen (itsestään).
##   "sulka"     – vasen käsi kuljettaa sulan tyveä vartta pitkin: E merkin kohdalla.
##   "haku"      – sulkapihdit sulan kärkeen (itsestään).
##   "kierto"    – sulka kiertyy varteen: E pohjassa kiristää, irti löysää. Pidä kireys vihreällä; yli rajan kuidut katkeavat.
##   "solmu"     – lanka sulan läpi, pääsolmu ja sakset: E katkaisee langan.
##   "lakka"     – lakkaneula kulkee varren yllä: E pään kohdalla. Silmään lakka tukkii silmän, sulkaan se liimaa kuidut.
##   "valmis"    – valmis perho, tähdet ja Reijon tuomio.
## Humalassa (drunk) pidin, sulka, kireys ja neula heiluvat. F pohjassa keskeyttää.
## Tulos: ok (perho valmis) ja fly {"type", "name", "quality", "hook", "thread", "feather", "loysat", "siirto", "kierto", "lakka"};
## sama sanakirja kelpaa perho_malli.gd valmis():lle, joten rannalla heitetään juuri se perho, joka sidottiin.

const Malli := preload("res://scripts/perho_malli.gd")
const T := preload("res://scripts/perhotarvikkeet.gd")

const HOOKS := [
	{"id": "kuiva", "name": "#14 kevyt kuivaperhokoukku"},
	{"id": "nymfi", "name": "#10 painava nymfikoukku"},
	{"id": "streameri", "name": "#6 pitkävartinen streamerikoukku"},
]
const THREADS := [
	{"id": "musta", "name": "musta lanka"},
	{"id": "oliivi", "name": "oliivi lanka"},
	{"id": "punainen", "name": "punainen lanka"},
]
const FEATHERS := [
	{"id": "kuiva", "name": "kukon niskasulka"},
	{"id": "nymfi", "name": "riikinkukon kehrä"},
	{"id": "streameri", "name": "marabou"},
]
const RIVINIMET := ["Koukku", "Lanka", "Sulka"]
const TYPE_NAMES := {"kuiva": "kuivaperho", "nymfi": "nymfi", "streameri": "streameri"}

const WRAPS := 5
const KIERROSTA := 3  # kierroksia painallusta kohti
const TOP_WIN := 0.62  # vihreän kaaren leveys (rad) varren yläpuolella
const TIE_TOL := 0.055  # sulan tyven sallittu etäisyys merkistä, osuus varresta
const TIE_KAUKANA := 0.16
const WIND_OK := Vector2(0.50, 0.80)
const WIND_OSUUS := 0.62  # osuus kierrosta, joka kireyden pitää olla vihreällä
const LAKKA_TOL := 0.055

const PITIMEN_R := 0.026  # lankapitimen kärjen kierros varren ympäri
const RIIPPU := 0.062  # vapaana roikkuvan langan pituus
const HARTIAT := Vector3(0, 0.2, 0.13)  # istuja: hartiat pöydän yläpuolella ja lähikuvan kameran takana

const HARTIAT_SOLMU := Vector3(0, 0.2, 0.05)  # sakset ja solmu: käsi kurottaa koukun silmän yli
const HARTIAT_LAATIKKO := Vector3(0.0, 0.12, 0.03)  # kurotus laatikolle
const LAATIKKO_SIVU := 0.12  # vasen lokero: hartiat sivulle, ettei käsivarsi mene vartalon yli olkanivelen rajalle

## Otteet: kasipeli.gd _otetaulu ja viimeisenä kierto työkalun oman akselin ympäri (1/24 kierrosta). Haettu testillä
## (perho_kuvat --osa=hae).
const OTTEET := {
	"koukku": [0.0012, Vector3(0, -0.001, 0), [0.75, 0.5, 0.15], LOYSA, 15, false, 0.0, Vector3(0.3, -1.0, 0.1), 22],
	"poiminta": [0.0012, Vector3(0, -0.001, 0), [0.75, 0.5, 0.15], LOYSA, 17, true, 0.6, Vector3(0.3, -1.0, 0.1), 4],
	"pidin": [0.0043, Vector3(0, -0.0505, 0), [0.75, 0.5, 0.15], LOYSA, 0, false, 0.6, Vector3(0.9, -0.4, 0.2), 12],
	"pihdit": [0.0012, Vector3(0, -0.0555, 0), [0.75, 0.5, 0.15], LOYSA, 17, false, -0.4, Vector3(0.6, -0.8, 0.2), 18],
	"sakset": [0.0024, Vector3(0, -0.066, 0), [0.75, 0.5, 0.15], LOYSA, 8, true, 1.2, Vector3(0.3, -1.0, 0.1), 18],
	"neula": [0.0051, Vector3(0, -0.052, 0), [0.75, 0.5, 0.15], LOYSA, 1, false, 1.2, Vector3(0.9, -0.4, 0.2), 10],
	"nuppi": [0.0092, Vector3(0, -0.001, 0), [0.75, 0.5, 0.15], LOYSA, 18, false, 0.6, Vector3(0.9, -0.4, 0.2), 20],
	"sulka": [0.0010, Vector3(0, -0.036, 0), [0.75, 0.5, 0.15], LOYSA, 22, true, 0.0, Vector3(0.6, -0.8, 0.2), 16],
}
## Työkalujen suunta kädestä kärkeen koukun kehyksessä: [nousu kärkeen, kääntö pystyakselin ympäri] (rad); 0,0 = -X (kohti mutkaa).
const SUUNTA := {"koukku": [0.15, 0.5], "poiminta": [0.0, PI / 2.0], "pidin": [0.85, 0.0], "pihdit": [0.2, 1.0], "sakset": [-0.2, -0.5], "neula": [-0.5, -0.4], "sulka": [0.5, 0.7]}

const HUUDOT := {
	"alku": [["reijo", "Istu alas! Sulka se määrää, mikä perho siitä tulee."], ["reijo", "Harjus nousee pintaan, taimen vaanii pohjassa."], ["", "Kato, perhonsidontaa! Mää en näkis noin pientä."]],
	"valinta": [["reijo", "Niskasulalle pikkukoukku, maraboulle pitkä varsi."], ["reijo", "Kehrä ja kymppikoukku, sillä se taimen lähtee."], ["", "Ota punaista lankaa, kala tykkää."]],
	"vaara_koukku": [["reijo", "Jaa, tuommonen yhistelmä. No, kala ei lue ohjeita."], ["reijo", "Tuo koukku on kyllä väärää paria sille sulalle."]],
	"pohja": [["reijo", "Lanka kireälle! Pohja pittää koko perhon kasassa."], ["reijo", "Vie pidin yli ja kiristä päällä."], ["", "Tuohan on ku virkkausta."]],
	"loysa": [["reijo", "Löysä kierros! Se purkautuu ensimmäiseen nykäsyyn."], ["reijo", "Oota, että pidin on päällä."], ["", "Lenkki jäi roikkumaan!"]],
	"sulka": [["reijo", "Silmän taakse tillaa. Ei ihan silmään kiinni."], ["", "Pitäkää sulasta kiinni, tuuli viepi!"]],
	"sivuun": [["reijo", "Vähän meni sivuun. Kala ei mittaa, mutta mää mittaan."], ["reijo", "Noo, siitä tulee sellanen persoonallinen."]],
	"kohdalleen": [["reijo", "Just siihen! Noin sitä pittää."], ["", "Noin se käy!"]],
	"kierto": [["reijo", "Tasasella kireyellä! Kierros kierroksen viereen."], ["reijo", "Kuuntele sulkaa. Se narisee ennen ku se katkiaa."]],
	"katkesi": [["reijo", "No nyt repes! Liian kovvaa vejit."], ["", "Oho, siinä lens höyheniä."]],
	"hyva_kierto": [["reijo", "No nyt on kaulus ku kukolla!"], ["reijo", "Siinähän se seisoo. Komia."]],
	"solmu": [["reijo", "Päättele ja sakset. Älä leikkaa sulkaa!"]],
	"lakka": [["reijo", "Tippa lakkaa päähän. Silmä jätetään auki."], ["", "Haisee ihan kynsilakalle."]],
	"silma": [["reijo", "Silmä meni umpeen! No, neulalla se aukiaa."]],
	"sulkaan": [["reijo", "Lakat sulkaan. Nyt se ui ku lauta."]],
	"mestari": [["reijo", "Tuon mää laittasin omaan rasiaan. Ja se on paljon sanottu."], ["reijo", "Kuka sua on opettanu? Tuohan on Renforsin luokkaa."]],
	"kelpaa": [["reijo", "Kyllä tuolla kalan saa. Eikä muuta."], ["reijo", "Ihan ehta perho. Virtaan vaan!"]],
	"huono": [["reijo", "Mun ensimmäinen oli rumempi. Vähän."], ["reijo", "Uskosta se on kiinni kalastaminenki."]],
}

var suunta := SUUNTA.duplicate(true)  # testi hakee
var osat := {}  # perhotarvikkeet.gd poyta()
var bot := false  # testi: syöte ohjelmasta (press, set_hold), kiinteä askel eikä näppäimiä
var ok := false
var fly := {}

var _vaihe := "istuu"
var _vt := 0.0  # aika vaiheessa
var _row := 2
var _sel := [0, 0, 0]
var _koukku := Transform3D()  # koukun kehys pöydän kehyksessä
var _perho: Node3D
var _tyokalut := {}  # nimi -> {"solmu", "tila": "poyta" | "kadessa" | "roikkuu", "t", "alku"}
var _lanka: MeshInstance3D
var _ang := 0.0  # lankapitimen tai pihtien kulma varren ympäri (0 = ylhäällä)
var _keinu := 0.0
var _lanka_x := 0.0  # langan paikka varressa (m)
var _nopea := -1.0  # käynnissä oleva pikakierto 0..1
var _nopea_alku := 0.0
var _nopea_ok := true
var _wraps_ok := 0
var _wraps_bad := 0
var _sulka: Node3D
var _sulka_u := 0.0
var _feather_x := 0.0  # sulan tyvi, osuus varresta
var _feather_v := 1.0
var _tie_err := -1.0
var _siirto := 0.0
var _tension := 0.45
var _u := 0.0  # sulan kierto 0..1
var _vihrea_t := 0.0
var _tasaisuus := -1.0  # vihreän osuus kierron lopussa
var _katkesi := false
var _nuppi_kulma := 0.0
var _sakset_t := -1.0
var _katkaistu := false
var _neula_x := 0.0
var _neula_v := 1.0
var _lakka := ""
var _lakka_t := -1.0
var _nykays := 0.0
var _hoyhenet: Array = []  # irronneet kuidut [Node3D, nopeus, aika]
var _lepo0 := {}


func _init() -> void:
	super()
	_rajaus = "istuu"
	kumarrus = 0.0


func _start() -> void:
	super()
	_omat.siirto = HARTIAT_LAATIKKO
	# Lähikuvan syväterävyys: pöytä ja joki pehmenevät perhon takana.
	_syva = CameraAttributesPractical.new()
	_syva.dof_blur_far_distance = 0.36
	_syva.dof_blur_far_transition = 0.35
	_syva.dof_blur_amount = 0.07
	_cam.attributes = _syva
	for n: String in ["pidin", "pihdit", "sakset", "neula"]:
		_tyokalut[n] = {"solmu": osat[n], "tila": "poyta", "t": 9.0, "alku": T.lepo(n)}
	_lanka = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = Malli.LANKA_R
	cm.bottom_radius = Malli.LANKA_R
	cm.height = 1.0
	cm.radial_segments = 6
	cm.rings = 1
	_lanka.mesh = cm
	_lanka.visible = false
	add_child(_lanka)
	for r: int in osat.valinnat:
		for n: Node3D in osat.valinnat[r]:
			_lepo0[n] = n.position
	_huuda("alku", 1.0, true)


func _exit_tree() -> void:
	# Pöytä takaisin kuntoon: työkalut huovalle, valinnat lokeroihin ja mutteri paikalleen.
	for n: String in _tyokalut:
		if is_instance_valid(_tyokalut[n].solmu):
			(_tyokalut[n].solmu as Node3D).transform = T.lepo(n)
	if is_instance_valid(osat.get("neula")):
		((osat.neula as Node3D).get_meta("tippa") as Node3D).visible = false
	for n: Node3D in _lepo0:
		if is_instance_valid(n):
			n.position = _lepo0[n]
	if is_instance_valid(osat.get("nuppi")):
		(osat.nuppi as Node3D).transform = T.nuppi_tf()
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		(isanta.solmu as Node3D).set_override("Head", Vector3.RIGHT, 0.0)
	super()


# --- Testin rajapinta ------------------------------------------------------------------------------------------------------

func press() -> void:
	_action()


func set_hold(on: bool) -> void:
	testi_alas = 1 if on else 0


func phase() -> String:
	return _vaihe


## rivi 0 = koukku, 1 = lanka, 2 = sulka
func select(row: int, idx: int) -> void:
	_sel[row] = idx


# --- Tiedot ------------------------------------------------------------------------------------------------------------------

func _hook() -> String:
	return HOOKS[_sel[0]].id


func _thread() -> String:
	return THREADS[_sel[1]].id


func _feather() -> String:
	return FEATHERS[_sel[2]].id


func _varsi() -> float:
	return Malli.KOUKUT[_hook()].len


func _merkki() -> float:
	return Malli.SULAT[_feather()].sido


func _kierto_tila() -> String:
	return "rikki" if _katkesi else ("ok" if _tasaisuus >= WIND_OSUUS or _tasaisuus < 0.0 else "loysa")


func _quality() -> float:
	var q := 1.0
	if _hook() != _feather():
		q -= 0.35
	q -= _wraps_bad * 0.07
	if _tie_err > TIE_TOL:
		q -= 0.12 if _tie_err < TIE_KAUKANA else 0.25
	if _katkesi:
		q -= 0.2
	elif _tasaisuus >= 0.0 and _tasaisuus < WIND_OSUUS:
		q -= 0.12
	if _lakka == "silma" or _lakka == "sulka":
		q -= 0.1
	return clampf(q, 0.15, 1.0)


func _stars(q: float) -> String:
	var n := clampi(roundi(q * 5.0), 1, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)


func _fly_name() -> String:
	var vari := _thread()
	match _feather():
		"kuiva":
			return "Harmaa kuivaperho (%s lanka)" % vari
		"nymfi":
			return "Riikinkukkonymfi (%s lanka)" % vari
	return "Musta marabou-streameri (%s lanka)" % vari


# --- Pelin kulku -------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0


func _process(delta: float) -> void:
	super(1.0 / 60.0 if bot else delta)  # testi etenee kiinteällä askeleella: hidas piirto ei hyppää ajoitusikkunoiden yli


func _peli(delta: float) -> void:
	_vt += delta
	_nykays = maxf(0.0, _nykays - delta * 3.0)
	match _vaihe:
		"istuu":
			if _vt > 1.7:
				_uusi("valinta")
				_huuda("valinta", 0.7)
		"valinta":
			_valitse()
		"kiinnitys":
			_kiinnita(delta)
		"pohja":
			_pohjalanka(delta)
		"pyrsto":
			_pyrsto()
		"sulka":
			_vie_sulkaa(delta)
		"haku":
			_hae_pihdit()
		"kierto":
			_kierra(delta)
		"solmu":
			_solmi(delta)
		"lakka":
			_lakkaa(delta)
		"valmis":
			if _vt > 0.7 and not _lakka.is_empty() and fly.is_empty():
				_tuomio()


func _action() -> void:
	if _end_t >= 0.0:
		return
	match _vaihe:
		"istuu":
			_uusi("valinta")
		"valinta":
			_aloita_sidonta()
		"pohja":
			if _nopea < 0.0 and _vt > 0.35:
				_kirista()
		"sulka":
			if _vt > 0.4:
				_sido()
		"solmu":
			if _solmu_valmis() and _sakset_t < 0.0:
				_sakset_t = 0.0
		"lakka":
			if _vt > NEULA_T[1] and _lakka_t < 0.0:
				_tiputa()
		"valmis":
			if _vt > 1.0:
				ok = true
				_quit()


func _valitse() -> void:
	if bot:
		return
	var vanha := [_row, _sel.duplicate()]
	kursori(true)
	if Syote.rulla() != 0:
		_sel[_row] = posmod(_sel[_row] - Syote.rulla(), 3)
	if Input.is_action_just_pressed("forward"):
		_row = (_row + 1) % 3  # rivit ovat pöydällä: sulka kauimpana
	if Input.is_action_just_pressed("back"):
		_row = (_row + 2) % 3
	if Input.is_action_just_pressed("left"):
		_sel[_row] = (_sel[_row] + 2) % 3
	if Input.is_action_just_pressed("right"):
		_sel[_row] = (_sel[_row] + 1) % 3
	if vanha != [_row, _sel]:
		_soi("napsu", -20.0, 1.0 + 0.1 * _row)


## Tarvikkeen klikkaus valitsee sen, ja valitun klikkaus aloittaa sidonnan (kuten E). Klikkaus ohi ei tee mitään.
func _klikkaa(_p: Vector2) -> bool:
	if _vaihe != "valinta":
		return false
	var pisteet := []
	for r in 3:
		for i in 3:
			pisteet.append((osat.valinnat[r][i] as Node3D).global_position)
	var k := Syote.osoitettu(_cam, pisteet, 60.0)
	if k < 0 or _sel[k / 3] == k % 3 and _row == k / 3:
		return k < 0
	_row = k / 3
	_sel[_row] = k % 3
	_soi("napsu", -20.0, 1.0 + 0.1 * _row)
	return true


func _aloita_sidonta() -> void:
	kursori(false)
	_koukku = T.koukun_paikka(_hook())
	_perho = Malli.new()
	add_child(_perho)
	_perho.alusta(_hook(), _thread(), _feather())
	_perho.transform = _koukku
	# Valittu lanka pitimeen.
	var pi: Node3D = osat.pidin
	var vanha: Node3D = pi.get_meta("rulla")
	var uusi := T.lankarulla(_thread())
	uusi.position = vanha.position
	pi.remove_child(vanha)
	vanha.queue_free()
	pi.add_child(uusi)
	pi.set_meta("rulla", uusi)
	_lanka.material_override = Malli.lanka_aine(_thread())
	_lanka_x = _varsi() * 0.9
	_ang = -1.5
	_uusi("kiinnitys")
	if _hook() != _feather():
		_sano("Koukku ja sulka eivät oikein sovi yhteen. Sidotaan silti.", 3.4)
		_huuda("vaara_koukku", 1.0, true)
	else:
		_sano("Koukku puristimeen ja lanka pitimeen.", 2.6)


const KIINNI_T := 1.25  # koukku leuoissa
const NUPPI_T := [1.3, 1.95]
const PIDIN_T := 2.0
const POHJAAN_T := 3.0


func _kiinnita(delta: float) -> void:
	if _vt >= KIINNI_T and _vt - delta < KIINNI_T:
		_soi("leuat", -12.0)
	if _vt >= NUPPI_T[1] and _vt - delta < NUPPI_T[1]:
		_soi("leuat", -9.0, 0.8)
		_nykays = 0.5
	_nuppi_kulma = -1.0 + 2.0 * smoothstep(NUPPI_T[0], NUPPI_T[1], _vt)
	if _vt >= POHJAAN_T:
		_keinu = -1.0
		_uusi("pohja")
		_sano("Pohjalanka: %s, kun pidin on vihreällä varren yläpuolella." % _nappi("interact"), 3.6)
		_huuda("pohja", 0.6)


## Lankapidin keinuu varren yli puolelta toiselle; painallus kiertää KIERROSTA kierrosta nopeasti.
func _pohjalanka(delta: float) -> void:
	var tehty := _wraps_ok + _wraps_bad
	if _nopea >= 0.0:
		_nopea += delta / 0.85
		var u := clampf(_nopea, 0.0, 1.0)
		_ang = _nopea_alku + (TAU * KIERROSTA - wrapf(_nopea_alku, -PI, PI)) * smoothstep(0.0, 1.0, u)
		var i0 := (tehty - 1) * KIERROSTA
		var n := WRAPS * KIERROSTA
		var tavoite := i0 + int(smoothstep(0.0, 1.0, u) * KIERROSTA + 0.02)
		while _perho.kierrokset.size() < tavoite:
			var i: int = _perho.kierrokset.size()
			_perho.lisaa_kierros(_perho.pohjan_kohta(i, n), _perho.pohjan_kohta(i + 1, n), 1.0 if not _nopea_ok and i % KIERROSTA == 1 else 0.0)
			_soi("lanka", -17.0, 1.0 + 0.05 * (i % KIERROSTA))
		_lanka_x = _perho.pohjan_kohta(i0, n) + (_perho.pohjan_kohta(i0 + KIERROSTA, n) - _perho.pohjan_kohta(i0, n)) * u
		if u >= 1.0:
			_nopea = -1.0
			_ang = 0.0
			_keinu = 0.0
			if tehty >= WRAPS:
				_uusi("pyrsto")
				_sano("Pyrstö varren takapäähän.", 2.0)
		return
	# Keinunta: kulma = 1,55 sin(w), ylhäällä nopeimmillaan. Humalassa rytmi nykii.
	_keinu += delta * (1.75 + 0.1 * tehty + sin(_t * 3.1) * drunk * 1.1)
	_ang = 1.55 * sin(_keinu)


func _kirista() -> void:
	_nopea_ok = absf(wrapf(_ang, -PI, PI)) < TOP_WIN / 2.0
	_nopea = 0.0
	_nopea_alku = _ang
	var p := _koukku * Vector3(_varsi() * 0.35, 0.013, 0)
	if _nopea_ok:
		_wraps_ok += 1
		_pop("Tiukka!", p, Color(0.6, 1.0, 0.55), 30)
		Sfx.palaute("onnistuminen", -16.0)
	else:
		_wraps_bad += 1
		_nykays = 0.6
		_pop("Löysä", p, Color(1.0, 0.62, 0.4), 30)
		_huuda("loysa", 0.7)


const PYRSTO_T := [0.95, 1.5, 2.45]  # vasen käsi pyrstön kanssa perillä, pyrstö kiinni, lanka edessä
const PYRSTO_KASI := [0.4, 1.6, 1.95]  # pyrstö otettu, irrotus, sulka otettu (kuvan ulkopuolella)


func _pyrsto() -> void:
	var x0 := _varsi() * 0.08
	var x1 := _varsi() * _merkki()
	if _vt >= PYRSTO_KASI[0] and _perho._pyrsto == null:
		_perho.pyrsto(false)
	if _vt >= PYRSTO_KASI[2] and _sulka == null:
		_sulka = Malli.irtosulka(_feather())
		add_child(_sulka)
	if _vt < PYRSTO_T[0]:
		_ang = 0.0
		_lanka_x = lerpf(_varsi() * 0.05, x0, smoothstep(0.0, PYRSTO_T[0], _vt))
	elif _vt < PYRSTO_T[1]:
		if _tila("pyrsto") == 0:
			_merkitse("pyrsto")
			_perho.pyrsto_kiinni()
		_ang = TAU * 3.0 * smoothstep(PYRSTO_T[0], PYRSTO_T[1], _vt)
		_lanka_x = x0
	else:
		var u := smoothstep(PYRSTO_T[1], PYRSTO_T[2], _vt)
		_perho.eteen(u)
		_ang = TAU * 4.0 * u
		_lanka_x = lerpf(x0, x1, u)
	if _vt >= PYRSTO_T[2] + 0.1:
		_perho.eteen(1.0)
		_ang = 0.0
		_feather_x = 0.12
		_feather_v = 1.0
		_uusi("sulka")
		_sano("%s varteen: %s, kun tyvi on merkin kohdalla." % [_iso(FEATHERS[_sel[2]].name), _nappi("interact")], 3.6)
		_huuda("sulka", 0.6)


static func _iso(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Vasen käsi kuljettaa sulan tyveä vartta pitkin edestakaisin.
func _vie_sulkaa(delta: float) -> void:
	if _tie_err >= 0.0:  # sidotaan: neljä kierrosta tyven päälle
		var u := clampf(_vt / 0.7, 0.0, 1.0)
		_ang = TAU * 4.0 * smoothstep(0.0, 1.0, u)
		_lanka_x = _feather_x * _varsi()
		if u >= 0.6 and _perho.sidottu < 0.0:
			_perho.sido(_feather_x * _varsi())
		if u >= 1.0:
			_uusi("haku")
		return
	_feather_x += _feather_v * delta * (0.5 + drunk * 0.35 * sin(_t * 4.0))
	if _feather_x > 1.02:
		_feather_v = -1.0
	elif _feather_x < 0.12:
		_feather_v = 1.0


func _sido() -> void:
	_tie_err = absf(_feather_x - _merkki())
	_feather_x = clampf(_feather_x, 0.35, 0.97)
	_siirto = (_feather_x - _merkki()) * _varsi()
	var p := _koukku * Vector3(_varsi() * 0.8, 0.017, 0)
	if _tie_err <= TIE_TOL:
		_pop("Kohdalleen!", p, Color(0.6, 1.0, 0.55), 32)
		Sfx.palaute("onnistuminen", -14.0)
		_huuda("kohdalleen", 0.7)
	else:
		_pop("Vähän sivuun" if _tie_err < TIE_KAUKANA else "Reilusti sivuun", p, Color(1.0, 0.62, 0.4), 32)
		_nykays = 0.5
		_huuda("sivuun", 0.8)
	_soi("lanka", -12.0, 0.9)
	_uusi("sulka")


const HAKU_T := [0.55, 1.15, 1.75]  # pihdit kädessä, kärki kiinni, aloituskulmassa


func _hae_pihdit() -> void:
	# Lanka kulkee sulan kiertoalueen takapäähän odottamaan.
	var u := smoothstep(0.0, 0.5, _vt)
	_lanka_x = lerpf(_feather_x * _varsi(), _perho.kiertokohta(1.0) - 0.0004, u)
	if _vt >= HAKU_T[1] and _tila("pihdit_kiinni") == 0:
		_merkitse("pihdit_kiinni")
		_soi("napsu", -12.0, 1.3)
	if _vt >= HAKU_T[2]:
		_perho.kaulus("ok")
		_ang = KIERTO_ALKU
		_tension = 0.4
		_uusi("kierto")
		_sano("Kierrä sulka: %s pohjassa kiristää, irti löysää. Pysy vihreällä." % _nappi("interact"), 4.0)
		_huuda("kierto", 0.8)


var _merkit := {}
var _syva: CameraAttributesPractical
var _paa_suunta := Vector3.FORWARD  # isännän katse hahmon kehyksessä


func _merkitse(k: String) -> void:
	_merkit[k] = 1


func _tila(k: String) -> int:
	return int(_merkit.get(k, 0))


const KIERTO_ALKU := -0.5


## Kireys nousee E pohjassa ja laskee irti; kierto etenee koko ajan, kun lanka on vähän kireällä.
func _kierra(delta: float) -> void:
	if _u >= 1.0:
		if _vt > 0.5:
			_solmu_alku()
		return
	var alas := testi_alas == 1 if bot else _painettu()
	var heilu := sin(_t * 5.3) * 0.16 + sin(_t * 2.1) * 0.12
	_tension = clampf(_tension + delta * ((0.62 if alas else -0.5) + heilu * (1.0 + drunk * 3.0)), 0.0, 1.05)
	if _tension >= 1.0:
		_tension = 0.55
		_katkesi_kuituja()
	var kr: int = Malli.SULAT[_feather()].kierrokset
	var nopeus := 0.95 / kr * clampf(_tension * 3.0, 0.0, 1.0)
	var ennen := _u
	_u = minf(1.0, _u + delta * nopeus)
	_ang = KIERTO_ALKU + _u * kr * TAU
	if _tension >= WIND_OK.x and _tension <= WIND_OK.y:
		_vihrea_t += _u - ennen
	if int(_u * kr * 2.0) != int(ennen * kr * 2.0):
		_soi("lanka", -20.0, 0.7 + _tension * 0.6)
	_perho.kierra(_u)
	if _u >= 1.0:
		_tasaisuus = _vihrea_t
		if not _katkesi and _tasaisuus < WIND_OSUUS:
			_perho.kaulus("loysa")
			_perho.kierra(1.0)
		var p := _koukku * Vector3(_varsi() * 0.35, 0.020, 0)
		if _katkesi:
			_pop("Harva", p, Color(1.0, 0.62, 0.4), 32)
		elif _tasaisuus >= WIND_OSUUS:
			_pop("Kaunis kierto!", p, Color(0.6, 1.0, 0.55), 34)
			Sfx.palaute("onnistuminen", -10.0)
			_huuda("hyva_kierto", 0.8)
		else:
			_pop("Epätasainen", p, Color(1.0, 0.8, 0.4), 32)
		_vt = 0.0


func _katkesi_kuituja() -> void:
	if not _katkesi:
		_katkesi = true
		_perho.kaulus("rikki")
		_perho.kierra(_u)
		_huuda("katkesi", 1.0, true)
	_soi("repeama", -8.0)
	_nykays = 1.0
	_sano("Liian kireällä: kuituja katkesi.", 2.4)
	var p := _koukku * Vector3(_perho.kiertokohta(_u), 0.004, 0)
	var l: Array = []
	for i in 7:
		l = [[Vector3.ZERO, Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)), Vector3.RIGHT, 0.008 * randf_range(0.6, 1.2), 0.16, 0.3]]
		var k: Node3D = Malli.kimppu(l, Malli.kuituaine(_feather()), i, 3)
		k.position = p
		add_child(k)
		_hoyhenet.append([k, Vector3(randf_range(-0.12, 0.12), randf_range(0.08, 0.22), randf_range(-0.12, 0.1)), 0.0])


# --- Solmu ja lakka ----------------------------------------------------------------------------------------------------------

const SOLMU_T := [0.75, 1.6, 2.9]  # pidin kädessä, lanka edessä, pää valmis
const SAKSET_T := [0.5, 0.95]  # pään valmistuttua: sakset otettu, perillä
const NEULA_T := [0.42, 0.95]


func _solmu_alku() -> void:
	_uusi("solmu")
	_sano("Lanka sulan läpi eteen ja pääsolmu.", 2.4)


func _solmu_valmis() -> bool:
	return _vt >= SOLMU_T[2] + SAKSET_T[1]


func _solmi(delta: float) -> void:
	var takana: float = _perho.kiertokohta(1.0) - 0.0004
	var edessa: float = _perho.paan_kohta()
	if _vt < SOLMU_T[0]:
		_lanka_x = takana
		_ang = PI
	elif _vt < SOLMU_T[1]:
		var u := smoothstep(SOLMU_T[0], SOLMU_T[1], _vt)
		_lanka_x = lerpf(takana, edessa, u)
		_ang = PI + TAU * (5.0 if _feather() != "kuiva" else 3.0) * u
		_perho.hopea(u)
	elif _vt < SOLMU_T[2]:
		var u := smoothstep(SOLMU_T[1], SOLMU_T[2], _vt)
		_perho.hopea(1.0)
		_perho.paa(u)
		_ang = PI + TAU * 6.0 * u
		_lanka_x = edessa
		if int(u * 6.0) != int(smoothstep(SOLMU_T[1], SOLMU_T[2], _vt - delta) * 6.0):
			_soi("lanka", -16.0, 1.15)
	elif _tila("paa") == 0:
		_merkitse("paa")
		_perho.paa(1.0)
		_ang = PI
		_sano("Pää valmis. %s katkaisee langan." % _iso(_nappi("interact")), 3.0)
		_huuda("solmu", 0.7)
	if _sakset_t >= 0.0:
		_sakset_t += delta
		if _sakset_t >= 0.16 and not _katkaistu:
			_katkaistu = true
			_soi("sakset", -8.0)
			_vapauta("pidin")
		if _sakset_t > 0.75:
			_neula_x = 0.55
			_neula_v = 1.0
			_uusi("lakka")
			_sano("Lakkatippa: %s, kun neula on pään kohdalla." % _nappi("interact"), 3.6)
			_huuda("lakka", 0.7)


func _paan_osuus() -> float:
	return _perho.paan_kohta() / _varsi()


func _lakkaa(delta: float) -> void:
	if _lakka_t >= 0.0:
		_lakka_t += delta
		_perho.lakkaa(_lakka, clampf((_lakka_t - 0.12) / 0.5, 0.0, 1.0))
		if _lakka_t > 1.1:
			_viesti_t = 0.0
			_uusi("valmis")
		return
	if _vt < NEULA_T[1]:
		return
	var silma: float = 1.0 + 2.2 * float(Malli.KOUKUT[_hook()].silma) / _varsi()
	_neula_x += _neula_v * delta * (0.42 + drunk * 0.3 * sin(_t * 4.4))
	if _neula_x > silma:
		_neula_v = -1.0
	elif _neula_x < 0.55:
		_neula_v = 1.0


func _tiputa() -> void:
	_lakka_t = 0.0
	var ero := _neula_x - _paan_osuus()
	var tol := maxf(LAKKA_TOL, 0.0017 / _varsi())
	var p := _koukku * Vector3(_varsi() * 0.5, 0.013, 0)
	_soi("tippa", -10.0)
	if absf(ero) <= tol:
		_lakka = "paa"
		_pop("Kiiltää!", p, Color(0.6, 1.0, 0.55), 32)
		Sfx.palaute("onnistuminen", -14.0)
	elif ero > 0.0:
		_lakka = "silma"
		_pop("Silmä tukkoon", p, Color(1.0, 0.62, 0.4), 32)
		_huuda("silma", 1.0, true)
	else:
		_lakka = "sulka"
		_pop("Lakkaa sulkaan", p, Color(1.0, 0.62, 0.4), 32)
		_huuda("sulkaan", 1.0, true)


func _tuomio() -> void:
	var q := _quality()
	fly = {"type": _feather(), "name": _fly_name(), "quality": q, "hook": _hook(), "thread": _thread(), "feather": _feather(),
		"loysat": _wraps_bad, "siirto": _siirto, "kierto": _kierto_tila(), "lakka": _lakka}
	Sfx.palaute("onnistuminen" if q >= 0.6 else "virhe", -8.0)
	_huuda("mestari" if q >= 0.93 else ("kelpaa" if q >= 0.6 else "huono"), 1.0, true, true)


# --- Kohdat: työkalut, lanka ja sulka ------------------------------------------------------------------------------------------

## Työkalun kanta pöydän kehyksessä: +Y kädestä kärkeen.
func _tyokanta(nimi: String) -> Basis:
	var q: Array = suunta[nimi]
	if nimi == "sulka" and _vaihe == "haku":  # sulan kärki nousee pystyyn, jotta pihdit saavat siitä kiinni kättä perhon eteen tuomatta
		var u := smoothstep(0.0, 0.6, _vt)
		q = [lerpf(q[0], 1.15, u), lerpf(q[1], 0.2, u)]
	var y := Vector3(-cos(q[0]) * cos(q[1]), sin(q[0]), -cos(q[0]) * sin(q[1])) if nimi != "sulka" else Vector3(cos(q[0]) * cos(q[1]), -sin(q[0]), cos(q[0]) * sin(q[1]))
	var z := (Vector3(0, 0, 1) - y * y.z).normalized()
	return _koukku.basis * Basis(y.cross(z), y, z)


func _pitimen_tf() -> Transform3D:
	return Transform3D(_tyokanta("pidin"), _koukku * (Malli.kehalla(_lanka_x + 0.0035, _ang, PITIMEN_R)))


## Vapaana roikkuva pidin: putki pystyssä, heiluu kevyesti.
func _riippuva_tf() -> Transform3D:
	var a := 0.05 * sin(_t * 2.3)
	var ylh := _koukku * Vector3(_lanka_x, 0, float(_perho.k.r))
	var alas := Vector3(sin(a), -cos(a), 0.03 * sin(_t * 1.7)).normalized()
	var z := (_koukku.basis.x - alas * _koukku.basis.x.dot(alas)).normalized()
	return Transform3D(Basis((-alas).cross(z), -alas, z), ylh + alas * RIIPPU)


func _sulan_pituus() -> float:
	return Malli.SULAT[_feather()].sulan_pituus


## Sulan käyttämä osuus tyvestä, kun kierto on kohdassa _u.
func _sulan_osuus() -> float:
	return lerpf(0.12, 0.58, _u)


func _pihtien_tf() -> Transform3D:
	var x: float = _perho.kiertokohta(_u) + 0.0006
	return Transform3D(_tyokanta("pihdit"), _koukku * Malli.kehalla(x, _ang, _sulan_pituus() * (1.0 - _sulan_osuus()) * 0.97))


## Sulan tyvi vasemmassa kädessä: kärki käden takana vasemmalla ylhäällä.
func _sulan_tf() -> Transform3D:
	var b := _tyokanta("sulka")
	var h := float(Malli.KOUKUT[_hook()].r) + 0.0008
	return Transform3D(b, _koukku * Vector3(_feather_x * _varsi(), h + (0.0 if _tie_err >= 0.0 else 0.0018), 0))


## Sulan kärki, kun vasen käsi pitää sitä.
func _sulan_karki() -> Vector3:
	var t := _sulan_tf()
	return t.origin - t.basis.y * _sulan_pituus() * 0.98


func _saksien_tf() -> Transform3D:
	var p := _koukku * Vector3(_perho.paan_kohta(), -float(_perho.k.r) - 0.0042, 0.0)
	return Transform3D(_tyokanta("sakset"), p)


func _neulan_tf() -> Transform3D:
	var lasku := 0.0
	if _lakka_t >= 0.0:
		lasku = sin(clampf(_lakka_t / 0.35, 0.0, 1.0) * PI)
	var x := _neula_x * _varsi()
	var h: float = float(_perho.k.r) + 0.0016
	if _neula_x > 1.0:
		h -= sin(float(_perho.k.alas)) * (x - _varsi())
	return Transform3D(_tyokanta("neula"), _koukku * Vector3(x, h + 0.0052 * (1.0 - lasku), 0))


func _huovalla(nimi: String) -> Transform3D:
	return Transform3D(_tyokanta(nimi), Vector3(0.33, 0.1, 0.12))


func _kaden_kohde() -> Array:
	match _vaihe:
		"kiinnitys":
			if _vt < 0.5:
				return ["koukku_laatikko", "poiminta", _poiminnan_tf(), 0.4]
			if _vt < NUPPI_T[1]:
				return ["koukku_leuka", "koukku", _koukun_ote_tf(), 0.62]
			if _vt < PIDIN_T + 0.4:
				return ["pidin_haku", "pidin", _huovalla("pidin"), 0.38]
			return ["pidin", "pidin", _pitimen_tf(), 0.5]
		"pohja", "pyrsto", "sulka":
			return ["pidin", "pidin", _pitimen_tf(), 0.5]
		"haku":
			if _vt < HAKU_T[0]:
				return ["pihdit_haku", "pihdit", _huovalla("pihdit"), 0.4]
			if _vt < HAKU_T[1]:
				return ["pihdit_karki", "pihdit", Transform3D(_tyokanta("pihdit"), _sulan_karki()), 0.5]
			return ["pihdit", "pihdit", _pihtien_tf(), 0.55]
		"kierto":
			return ["pihdit", "pihdit", _pihtien_tf(), 0.55]
		"solmu":
			if _vt < 0.3:
				return ["pihdit_pois", "pihdit", _huovalla("pihdit"), 0.32]
			if _vt < SOLMU_T[2] + 0.12:
				return ["pidin_taas", "pidin", _pitimen_tf(), 0.42]
			if _vt < SOLMU_T[2] + SAKSET_T[0]:
				return ["sakset_haku", "sakset", _huovalla("sakset"), 0.36]
			return ["sakset", "sakset", _saksien_tf(), 0.45]
		"lakka":
			if _vt < NEULA_T[0]:
				return ["neula_haku", "neula", _huovalla("neula"), 0.4]
			return ["neula", "neula", _neulan_tf(), 0.55]
	return []


## Sormet laatikon koukun päällä väliseinien yläpuolella.
func _poiminnan_tf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, (1.0 - _sel[0]) * 0.21) * _tyokanta("poiminta"), T.LAATIKKO + Vector3((_sel[0] - 1.0) * T.SARAKE + 0.012, 0.037, T.RIVIT[0]))


## Koukku sormissa: kärki (työkalun origo) on koukun silmässä.
func _koukun_ote_tf() -> Transform3D:
	return Transform3D(_tyokanta("koukku"), _koukku * Vector3(_varsi() + 0.0015, 0, 0))


func _vasemman_kohde() -> Array:
	match _vaihe:
		"kiinnitys":
			if _vt < 0.7:
				return []
			return _nuppiote()
		"pohja", "kierto", "solmu":
			return _nuppiote()
		"pyrsto":
			if _vt < PYRSTO_KASI[0]:
				return ["pyrsto_haku", "sulka", _vasen_sivussa(), 0.38]
			if _vt < PYRSTO_KASI[1]:
				return ["pyrsto", "sulka", _pyrston_tf(), 0.5]
			if _vt < PYRSTO_KASI[2]:
				return ["sulka_haku", "sulka", _vasen_sivussa(), 0.34]
			return ["sulka", "sulka", _sulan_tf_alku(), 0.6]
		"sulka":
			return ["sulka", "sulka", _sulan_tf(), 0.6]
		"haku":
			return ["sulka", "sulka", _sulan_tf(), 0.6] if _vt < HAKU_T[1] + 0.05 else _nuppiote()
	return []


## Vasen käsi kuvan vasemmalla puolella: sieltä se tuo pyrstön ja sulan.
func _vasen_sivussa() -> Transform3D:
	return Transform3D(_tyokanta("sulka"), _koukku.origin + Vector3(-0.13, 0.02, 0.05))


func _nuppiote() -> Array:
	var t := T.nuppi_tf()
	return ["nuppi", "nuppi", Transform3D(t.basis * Basis(Vector3.UP, 0.35 * _nuppi_kulma), t.origin), 0.5]


## Vasen käsi pitää pyrstöä varren takapäässä.
func _pyrston_tf() -> Transform3D:
	return Transform3D(_tyokanta("sulka"), _koukku * Vector3(_varsi() * 0.08 + 0.004, float(_perho.k.r) + 0.0006, 0))


func _sulan_tf_alku() -> Transform3D:
	_feather_x = 0.12
	return _sulan_tf()


# --- Näkyvät osat -----------------------------------------------------------------------------------------------------------------

func _vapauta(nimi: String) -> void:
	var q: Dictionary = _tyokalut[nimi]
	if q.tila != "poyta":
		q.alku = (q.solmu as Node3D).transform
		q.tila = "poyta"
		q.t = 0.0


func _ota(nimi: String, tila: String) -> void:
	var q: Dictionary = _tyokalut[nimi]
	if q.tila != tila:
		q.alku = (q.solmu as Node3D).transform if q.tila != "poyta" or tila != "kadessa" else q.alku
		q.t = 9.0 if q.tila == "poyta" else 0.0  # huovalta suoraan käteen (kuvan ulkopuolella)
		q.tila = tila


func _nayta(delta: float) -> void:
	# Valinnat nousevat lokeroistaan.
	for r: int in osat.valinnat:
		for i in 3:
			var n: Node3D = osat.valinnat[r][i]
			var nousu := 0.0
			if _vaihe == "valinta" and _sel[r] == i:
				nousu = 0.02 + (0.004 * sin(_t * 4.0) if r == _row else -0.008)
			n.position.y = move_toward(n.position.y, float(_lepo0[n].y) + nousu, maxf(delta * 0.12, 0.0) if delta > 0.0 else 1.0)
	# Mutteri kääntyy käden mukana.
	var nt := T.nuppi_tf()
	(osat.nuppi as Node3D).transform = Transform3D(nt.basis * Basis(Vector3.UP, _nuppi_kulma * 1.0), nt.origin)
	if _perho != null:
		_perho.visible = _vaihe != "kiinnitys" or _vt > 0.5
	# Työkalujen tilat käden kohteen mukaan.
	var malli: String = ""
	var ko := _kaden_kohde()
	if not ko.is_empty():
		malli = ko[1]
	var perilla: float = _liuku["_r"].t
	for n: String in _tyokalut:
		var q: Dictionary = _tyokalut[n]
		q.t = float(q.t) + delta
		if n == malli:
			if ko[0] == _liuku["_r"].avain and (perilla > float(ko[3]) * 0.85 or q.tila == "kadessa"):
				_ota(n, "kadessa")
		elif q.tila == "kadessa":
			if n != "pidin" and str(ko[0] if not ko.is_empty() else "").ends_with("_haku") and (ko[0] != _liuku["_r"].avain or perilla < float(ko[3]) * 0.85):
				continue  # pysyy kädessä kuvan reunan yli
			if n == "pidin" and not _katkaistu and _vaihe in ["haku", "kierto", "solmu"]:
				_ota(n, "roikkuu")
			else:
				_vapauta(n)
	((osat.neula as Node3D).get_meta("tippa") as Node3D).visible = _vaihe == "lakka" and _lakka_t < 0.12
	# Irronneet kuidut leijuvat.
	for q: Array in _hoyhenet:
		q[2] += delta
		q[1] = (q[1] as Vector3).lerp(Vector3(0.05, -0.05, 0.02), 1.0 - exp(-3.0 * delta))
		(q[0] as Node3D).position += (q[1] as Vector3) * delta
		(q[0] as Node3D).rotation += Vector3(2.0, 1.0, 3.0) * delta
		if q[2] > 2.2:
			(q[0] as Node3D).queue_free()
	_hoyhenet = _hoyhenet.filter(func(q: Array) -> bool: return q[2] <= 2.2)
	# Hartiat: istuja nojaa lähemmäs lähikuvassa.
	_omat.siirto = _omat.siirto.move_toward(HARTIAT_LAATIKKO + Vector3(minf(_sel[0] - 1.0, 0.0) * LAATIKKO_SIVU, 0, 0) if _vaihe in ["istuu", "valinta"] or (_vaihe == "kiinnitys" and _vt < 0.5) else (HARTIAT if _vaihe != "solmu" else HARTIAT_SOLMU), delta * 0.6)


## Käsien jälkeen: työkalut todelliseen käteen, sitten lanka ja sulka työkalujen mukaan.
func _kadet_valmis() -> void:
	for n: String in _tyokalut:
		var q: Dictionary = _tyokalut[n]
		var s: Node3D = q.solmu
		var kohde := T.lepo(n)
		match q.tila:
			"kadessa":
				if _omat._tyokalut.has("_r"):
					kohde = _oikeasti(n)
			"roikkuu":
				kohde = _riippuva_tf()
		var u := smoothstep(0.0, 0.3, float(q.t)) if q.tila != "poyta" else smoothstep(0.0, 0.45, float(q.t))
		if q.tila == "poyta" and u < 1.0:  # putoaa pois kuvasta
			s.transform = Transform3D((q.alku as Transform3D).basis, (q.alku as Transform3D).origin + Vector3(0.0, -0.17, 0.0) * u)
		else:
			s.transform = kohde if u >= 1.0 else _vali(q.alku, kohde, u)
	if _perho == null:
		return
	if _vaihe == "kiinnitys" and _vt < KIINNI_T and _omat._tyokalut.has("_r"):
		# Koukku sormissa matkalla leukoihin.
		var kasi := _oikeasti("koukku")
		_perho.transform = _vali(kasi * _koukun_ote_tf().affine_inverse() * _koukku, _koukku, smoothstep(KIINNI_T - 0.22, KIINNI_T, _vt))  # leuat vetävät loppumatkan
	else:
		_perho.transform = _koukku
		if _nykays > 0.0:
			_perho.transform = _koukku.translated(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0004 * _nykays)
	if _vaihe == "pyrsto" and _perho._pyrsto != null:  # pyrstö tulee sormissa
		var pero := Transform3D()
		if _vt < PYRSTO_T[0] and _omat._tyokalut.has("_l"):
			pero = _pyrston_tf().affine_inverse() * _koukku
			pero = _koukku.affine_inverse() * _omat.kadessa("_l") * (_ote("sulka", "_l").kasi as Transform3D).affine_inverse() * pero
		(_perho._pyrsto as Node3D).transform = pero
	_aseta_lanka()
	_aseta_sulka()
	# Sakset: terät kiinni leikatessa.
	var auki := 0.32
	if _sakset_t >= 0.0:
		auki *= clampf(absf(_sakset_t - 0.18) / 0.16, 0.0, 1.0)
	var terat: Array = (osat.sakset as Node3D).get_meta("terat")
	for i in 2:
		(terat[i] as Node3D).rotation.z = auki * (0.5 if i == 0 else -0.5) if _tyokalut["sakset"].tila == "kadessa" else 0.0


## Työkalun paikka todellisessa kädessä: ote liukuu, joten kehys lasketaan käden luusta ja työkalun omasta otteesta.
func _oikeasti(malli: String) -> Transform3D:
	return _omat.kadessa("_r") * (_ote(malli).kasi as Transform3D).affine_inverse()


func _aseta_lanka() -> void:
	var pi: Dictionary = _tyokalut["pidin"]
	var nakyy: bool = pi.tila != "poyta" and _vaihe not in ["valinta", "istuu"] and not _katkaistu and (_vaihe != "kiinnitys" or _vt > PIDIN_T + 0.7)
	_lanka.visible = nakyy
	if not nakyy:
		return
	var karki: Vector3 = (pi.solmu as Node3D).transform.origin
	var k := _koukku.affine_inverse() * karki
	# Lanka irtoaa varresta sivuten: kosketuskohta on säteen verran pitimen kulmaa jäljessä.
	var r: float = _perho.sade(_lanka_x) + Malli.LANKA_R
	var et := maxf(Vector2(k.y, k.z).length(), r * 1.01)
	var th := atan2(-k.z, k.y) - acos(clampf(r / et, 0.0, 1.0))
	var a := _koukku * Malli.kehalla(_lanka_x, th, r)
	var d := karki - a
	var y := d.normalized()
	var z := (_koukku.basis.z - y * _koukku.basis.z.dot(y)).normalized()
	_lanka.transform = Transform3D(Basis(y.cross(z), y * d.length(), z), (a + karki) / 2.0)


## Irtosulka: vasemmassa kädessä, kun sitä kuljetetaan; kierrossa varren ja pihtien välissä, lyhenee tyvestä.
func _aseta_sulka() -> void:
	if _sulka == null:
		return
	var nakyy := _vaihe in ["pyrsto", "sulka", "haku", "kierto"] or (_vaihe == "solmu" and _vt < 0.3)
	_sulka.visible = nakyy
	if not nakyy:
		return
	var tyvi: Vector3
	var karki: Vector3
	if _vaihe in ["pyrsto", "sulka"] or (_vaihe == "haku" and _vt < HAKU_T[1]):
		var t := _sulan_tf()
		if _tie_err < 0.0 and _omat._tyokalut.has("_l"):
			t = _omat.kadessa("_l") * (_ote("sulka", "_l").kasi as Transform3D).affine_inverse()
		tyvi = t.origin
		karki = t.origin - t.basis.y * _sulan_pituus()
	else:
		var x: float = _perho.kiertokohta(_u)
		var pt := (osat.pihdit as Node3D).transform
		karki = pt.origin - pt.basis.y * 0.004
		var kk := _koukku.affine_inverse() * karki
		tyvi = _koukku * Malli.kehalla(x, atan2(-kk.z, kk.y) - 1.45, _perho._rungon_sade(_u) + 0.0003)
	if not is_equal_approx(_sulka_u, _sulan_osuus() if _vaihe in ["kierto", "solmu"] else 0.0):
		_sulka_u = _sulan_osuus() if _vaihe in ["kierto", "solmu"] else 0.0
		_sulka.set_meta("alku", Malli.sulan_alku(_sulka, _sulka_u))
	var alku: Vector3 = _sulka.get_meta("alku", Vector3.ZERO)
	var l: float = _sulka.get_meta("pituus")
	var loppu := Vector3(l, sin(1.6) * l * 0.06, 0) if _feather() != "nymfi" else Vector3(l * 0.94, sin(3.2) * l * 0.03, 0)
	# Sulan alkupiste tyveen ja kärki pihteihin: kierto suuntien mukaan ja mittakaava väliin (jousto alle 10 %).
	var va := loppu - alku
	var vb := karki - tyvi
	var ax := va.normalized()
	var bx := vb.normalized()
	var az := (Vector3(0, 0, 1) - ax * ax.z).normalized()
	var bzv := _koukku.basis.x if _vaihe in ["kierto", "solmu"] else _koukku.basis.z
	var bz := (bzv - bx * bzv.dot(bx)).normalized()
	var ba := Basis(ax, az.cross(ax), az)
	var bb := Basis(bx, bz.cross(bx), bz)
	var m := vb.length() / va.length()
	var b := bb * Basis.from_scale(Vector3(m, 1, 1)) * ba.transposed()
	_sulka.transform = Transform3D(b, tyvi - b * alku)


# --- Kamera ---------------------------------------------------------------------------------------------------------------------------

func _varren_keski() -> Vector3:
	return T.koukun_paikka(_hook()) * Vector3(_varsi() * 0.5, -0.001, 0)


func _rajaukset() -> Dictionary:
	var c := _varren_keski()
	var iso := 1.0 if _hook() != "streameri" else 1.35  # pitkä koukku ja marabou tarvitsevat tilaa
	var pit := {"kuiva": 17.0, "nymfi": 18.0, "streameri": 25.0}[_hook()] as float
	return {
		"istuu": [Vector3(0.12, 0.47, 0.78), Vector3(-0.42, 0.235, -0.2), 60.0],
		"valinta": [Vector3(0.0, 0.46, 0.34), T.LAATIKKO + Vector3(0.0, 0.0, -0.004), 34.0],
		"kiinni": [Vector3(0.03, 0.315, 0.56), Vector3(0.028, 0.182, 0.268), 27.0],
		"sido": [c + Vector3(-0.012, 0.082, 0.236), c + Vector3(0.004, 0.0, 0.0), pit],
		"pohja": [c + Vector3(-0.012, 0.086, 0.236), c + Vector3(0.006, 0.008, 0.0), maxf(pit, 21.0)],
		"kierto": [c + Vector3(-0.012, 0.088, 0.236), c + Vector3(0.010, 0.002, 0.0), 26.0],
		"lakka": [c + Vector3(-0.004, 0.082, 0.236), c + Vector3(0.006, 0.001, 0.0), pit * 0.85],
		"valmis": [c + Vector3(0.100, -0.010, 0.104) * iso, c + Vector3(-0.004, 0.018, 0.003) * iso, 42.0],  # perho profiilissa, Reijo katsoo takana
	}


func _kuvakulma() -> Array:
	match _vaihe:
		"istuu", "valinta":
			_rajaus = _vaihe
		"kiinnitys":
			_rajaus = "valinta" if _vt < 0.5 else ("kiinni" if _vt < PIDIN_T else "sido")
		"pohja":
			_rajaus = "pohja"
		"haku", "kierto":
			_rajaus = "kierto"
		"lakka":
			_rajaus = "lakka"
		"valmis":
			_rajaus = "valmis"
		_:
			_rajaus = "sido"
	return _rajaukset()[_rajaus]


func _update_camera(delta: float) -> void:
	super(delta)
	if _syva != null:
		_syva.dof_blur_far_enabled = _rajaus in ["sido", "pohja", "kierto", "lakka", "valmis"]
		_syva.dof_blur_far_distance = 0.36 if _rajaus != "valmis" else 1.6
	_isanta_katsoo(delta)


## Reijo kääntää päätään: ensin sitojaan, sitten perhoon.
func _isanta_katsoo(delta: float) -> void:
	if not isanta.has("solmu") or not is_instance_valid(isanta.solmu):
		return
	var h: Node3D = isanta.solmu
	var p := kaukaa.affine_inverse() * (_cam.global_position if _vaihe == "istuu" else to_global(_varren_keski()))
	var d := (h.global_transform.affine_inverse() * p - (h.bone_position("Head") as Vector3)).normalized()
	_paa_suunta = _paa_suunta.lerp(d, 1.0 - exp(-4.0 * delta)).normalized()
	var akseli := Vector3.FORWARD.cross(_paa_suunta)
	if akseli.length() > 0.01:
		h.set_override("Head", akseli.normalized(), minf(Vector3.FORWARD.angle_to(_paa_suunta), 0.65))


# --- Otteet ja sormet --------------------------------------------------------------------------------------------------------------------

func _otetaulu() -> Dictionary:
	return OTTEET


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r", oma := NAN) -> Dictionary:
	var o := super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var k := (float(OTTEET[malli][8]) if is_nan(oma) else oma) * TAU / 24.0
	var at: Vector3 = OTTEET[malli][1]
	o.kasi = Transform3D(Basis(Vector3.UP, k), Vector3(0, at.y, 0)) * Transform3D(Basis(), -Vector3(0, at.y, 0)) * (o.kasi as Transform3D)
	return o


func _otteen_sormet(_malli: String, rots: Dictionary) -> Dictionary:
	return rots


func _huudot() -> Dictionary:
	return HUUDOT


func _aanitaulu() -> Dictionary:
	return {
		"napsu": [[[2100.0, 0.25, 90.0], [3300.0, 0.12, 120.0]], 0.5, 160.0, 0.08],
		"leuat": [[[1450.0, 0.35, 45.0], [2750.0, 0.2, 60.0], [4100.0, 0.1, 80.0]], 0.5, 120.0, 0.2],
		"lanka": [[[620.0, 0.05, 30.0]], 0.45, 34.0, 0.16],
		"sakset": [[[3900.0, 0.22, 38.0], [5200.0, 0.16, 46.0]], 0.7, 60.0, 0.2],
		"repeama": [[[300.0, 0.1, 40.0]], 0.9, 22.0, 0.26],
		"tippa": [[[880.0, 0.35, 34.0], [1320.0, 0.16, 48.0]], 0.05, 200.0, 0.16],
	}


# --- Käyttöliittymä -------------------------------------------------------------------------------------------------------------------------

func _ohjeteksti() -> String:
	var e := Settings.cap("interact")
	var f := "   %s lopeta" % Lopetus.cap()
	match _vaihe:
		"valinta":
			return "[Hiiri] tai %s rivi   [Rulla] tai %s vaihtoehto   %s sitomaan" % [Settings.pair("forward", "back"), Settings.pair("left", "right"), e] + f
		"pohja":
			return "%s kun pidin on vihreällä" % e + f
		"sulka":
			return "%s kun tyvi on merkin kohdalla" % e + f
		"kierto":
			return "%s pohjassa kiristää, irti löysää" % e + f
		"solmu":
			return ("%s katkaise lanka" % e + f) if _solmu_valmis() else f.strip_edges()
		"lakka":
			return "%s kun neula on pään kohdalla" % e + f
		"valmis":
			return "%s rannalle heittämään" % e if _vt > 1.0 else ""
	return f.strip_edges()


func _tilanne() -> String:
	match _vaihe:
		"valinta":
			return "Valitse koukku, lanka ja sulka"
		"pohja":
			return "Pohjalanka %d / %d" % [_wraps_ok + _wraps_bad, WRAPS]
		"sulka":
			return "Sulka sidontakohtaan"
		"kierto":
			return "Sulan kierto %d / %d" % [mini(int(_u * int(Malli.SULAT[_feather()].kierrokset)) + 1, Malli.SULAT[_feather()].kierrokset), Malli.SULAT[_feather()].kierrokset]
		"lakka":
			return "Lakkatippa päähän"
	return ""


func _hud_esteet(s: Vector2) -> Array:
	match _vaihe:
		"istuu", "valmis":
			if not isanta.has("solmu") or not is_instance_valid(isanta.solmu):
				return []
			# Kupla ei peitä Reijon kasvoja eikä valmista perhoa.
			var h: Node3D = isanta.solmu
			var paa: Vector3 = h.bone_position("Head")
			var l := []
			var kierto: Basis = h.bone_delta("Head")
			for d: Vector3 in [Vector3(-0.12, 0.24, -0.05), Vector3(0.12, 0.24, -0.05), Vector3(-0.12, -0.05, -0.1), Vector3(0.12, -0.05, -0.1)]:
				l.append(kaukaa * (h.global_transform * (paa + kierto * d)))
			var r := [Huutelu.este(_cam, l, 6.0, s)]
			if _vaihe == "valmis":
				r.append(Huutelu.este(_cam, [to_global(_koukku.origin), to_global(_koukku * Vector3(_varsi(), 0, 0))], 70.0, s))
			return r
		"valinta":
			return [Rect2(s.x * 0.12, 110, s.x * 0.76, s.y - 200)]
	return [Rect2(s.x * 0.28, 120, s.x * 0.44, s.y - 230)]


func _kaari(ci: Control, x: float, r: float, a: float, b: float, c: Color, w: float) -> void:
	var v := PackedVector2Array()
	for i in 25:
		v.append(_ruudulla(_koukku * Malli.kehalla(x, lerpf(a, b, i / 24.0), r)))
	ci.draw_polyline(v, c, w, true)


func _nuoli(ci: Control, p: Vector3, c: Color) -> void:
	var q := _ruudulla(p) + Vector2(0, -6 - 4.0 * sin(_t * 6.0))
	var v := PackedVector2Array([q, q + Vector2(-11, -19), q + Vector2(11, -19)])
	ci.draw_colored_polygon(v, c)
	v.append(q)
	ci.draw_polyline(v, Color(0.08, 0.1, 0.06, 0.9), 2.0, true)


const VIHREA := Color(0.42, 0.95, 0.4)


func _piirra_peli(ci: Control, s: Vector2, f: Font, vaalea: Color, esteet: Array) -> void:
	match _vaihe:
		"valinta":
			for r in 3:
				var n: Node3D = osat.valinnat[r][_sel[r]]
				var q := _ruudulla(global_transform.affine_inverse() * n.global_position)
				var nimi: String = [HOOKS, THREADS, FEATHERS][r][_sel[r]].name
				var oma := r == _row
				var w := f.get_string_size(nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24.0
				var alla: float = [34.0, 30.0, -78.0][r]
				var bx := Rect2(clampf(q.x - w / 2.0, 8.0, s.x - w - 8.0), q.y + alla, w, 30)
				MG.box(ci, bx, Color(0.98, 0.93, 0.78, 0.96) if oma else Color(0.1, 0.09, 0.08, 0.74), 8, 3 if oma else 0, Color(0.85, 0.55, 0.15) if oma else Color(0, 0, 0, 0), 2 if oma else 0)
				ci.draw_string(f, bx.position + Vector2(12, 21), nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.13, 0.06) if oma else vaalea)
				if oma:
					for sx: float in [-1.0, 1.0]:
						var k := Vector2(bx.get_center().x + sx * (w / 2.0 + 16.0 + 3.0 * sin(_t * 5.0)), bx.get_center().y)
						ci.draw_colored_polygon(PackedVector2Array([k + Vector2(sx * 9.0, 0), k + Vector2(-sx * 4.0, -9), k + Vector2(-sx * 4.0, 9)]), Color(1.0, 0.8, 0.35))
		"pohja":
			if _nopea < 0.0:
				var x := _lanka_x + 0.0035
				_kaari(ci, x, PITIMEN_R, -1.6, 1.6, Color(1, 1, 1, 0.3), 4.0)
				_kaari(ci, x, PITIMEN_R, -TOP_WIN / 2.0, TOP_WIN / 2.0, Color(0.1, 0.2, 0.08, 0.7), 12.0)
				_kaari(ci, x, PITIMEN_R, -TOP_WIN / 2.0, TOP_WIN / 2.0, VIHREA, 8.0)
				var on := absf(_ang) < TOP_WIN / 2.0
				var q := _ruudulla(_koukku * Malli.kehalla(x, _ang, PITIMEN_R))
				ci.draw_circle(q, 10.0, Color(0.1, 0.08, 0.05), true, -1.0, true)
				ci.draw_circle(q, 7.5, Color(1, 1, 0.75) if on else Color(1.0, 0.75, 0.3), true, -1.0, true)
		"sulka":
			if _tie_err < 0.0:
				var r: float = float(_perho.k.r) + 0.0012
				var m := _merkki() * _varsi()
				var a := _ruudulla(_koukku * Vector3(m - TIE_TOL * _varsi(), -r, 0))
				var b := _ruudulla(_koukku * Vector3(m + TIE_TOL * _varsi(), -r, 0))
				ci.draw_line(a, b, Color(0.1, 0.2, 0.08, 0.8), 11.0, true)
				ci.draw_line(a, b, VIHREA, 7.0, true)
				_nuoli(ci, _koukku * Vector3(m, r + 0.0025, 0), VIHREA)
		"kierto":
			_piirra_kireys(ci, s, f, vaalea)
			esteet.append(Rect2(s.x - 190, s.y * 0.24, 180, s.y * 0.5))
		"lakka":
			if _lakka_t < 0.0:
				var r: float = float(_perho.k.r) + 0.0024
				var m: float = _perho.paan_kohta()
				var tol := maxf(LAKKA_TOL, 0.0017 / _varsi()) * _varsi()
				var a := _ruudulla(_koukku * Vector3(m - tol, -r, 0))
				var b := _ruudulla(_koukku * Vector3(m + tol, -r, 0))
				ci.draw_line(a, b, Color(0.1, 0.2, 0.08, 0.8), 11.0, true)
				ci.draw_line(a, b, VIHREA, 7.0, true)
		"valmis":
			if not fly.is_empty():
				_piirra_kortti(ci, s, f, esteet)


## Kireysmittari: pystypalkki, vihreä alue ja punainen raja.
func _piirra_kireys(ci: Control, s: Vector2, f: Font, vaalea: Color) -> void:
	var r := Rect2(s.x - 128, s.y * 0.28, 34, s.y * 0.42)
	MG.box(ci, r.grow(12).grow_individual(26, 22, 26, 0), Color(0.08, 0.07, 0.06, 0.78), 12)
	ci.draw_string(f, Vector2(r.position.x - 38, r.position.y - 10), "KIREYS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 76, 16, vaalea)
	var y := func(v: float) -> float: return r.end.y - r.size.y * clampf(v, 0.0, 1.0)
	ci.draw_rect(r, Color(0.35, 0.3, 0.22))
	ci.draw_rect(Rect2(r.position.x, y.call(1.0), r.size.x, y.call(0.92) - y.call(1.0)), Color(0.85, 0.2, 0.14))
	ci.draw_rect(Rect2(r.position.x, y.call(WIND_OK.y), r.size.x, y.call(WIND_OK.x) - y.call(WIND_OK.y)), Color(0.3, 0.72, 0.28))
	for i in 11:
		ci.draw_line(Vector2(r.position.x, y.call(i / 10.0)), Vector2(r.position.x + (12 if i % 5 == 0 else 7), y.call(i / 10.0)), Color(0, 0, 0, 0.45), 1.5)
	ci.draw_rect(r, Color(0.9, 0.85, 0.72), false, 2.0)
	var vy: float = y.call(_tension)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 4, vy), Vector2(r.position.x - 22, vy - 11), Vector2(r.position.x - 22, vy + 11)]), Color(1.0, 0.85, 0.35))
	ci.draw_line(Vector2(r.position.x - 4, vy), Vector2(r.end.x + 4, vy), Color(1, 0.97, 0.85), 3.0, true)


func _piirra_kortti(ci: Control, s: Vector2, f: Font, esteet: Array) -> void:
	var q: float = fly.quality
	var rivit: Array = []
	if _hook() != _feather():
		rivit.append("Koukku ei sovi sulkaan")
	if _wraps_bad > 0:
		rivit.append("Löysiä kierroksia %d" % _wraps_bad)
	if _tie_err > TIE_TOL:
		rivit.append("Sulka sivussa merkistä")
	if _katkesi:
		rivit.append("Kuituja katkesi")
	elif _kierto_tila() == "loysa":
		rivit.append("Epätasainen kierto")
	if _lakka != "paa":
		rivit.append("Silmä tukossa" if _lakka == "silma" else "Lakkaa sulassa")
	if rivit.is_empty():
		rivit.append("Virheetön sidonta")
	var w := maxf(392.0, f.get_string_size(str(fly.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 44.0)
	var r := Rect2(s.x - w - 34.0, s.y * 0.5 - 90.0, w, 116.0 + 24.0 * rivit.size())
	MG.box(ci, r, Color(0.97, 0.93, 0.8, 0.96), 10, 6, Color(0.42, 0.3, 0.16), 3)
	ci.draw_string(f, r.position + Vector2(0, 36), str(fly.name), HORIZONTAL_ALIGNMENT_CENTER, w, 21, Color(0.2, 0.13, 0.07))
	ci.draw_string(f, r.position + Vector2(0, 76), _stars(q), HORIZONTAL_ALIGNMENT_CENTER, w, 34, Color(0.8, 0.5, 0.08))
	for i in rivit.size():
		ci.draw_string(f, r.position + Vector2(0, 108 + 24 * i), str(rivit[i]), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(0.36, 0.26, 0.16))
	esteet.append(r)
