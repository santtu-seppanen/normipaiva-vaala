extends "res://scripts/kasipeli.gd"
## Kino Kalevalan filmin liimaus (#59): pelaaja seisoo projektorikärryn takana ja liimaa katkenneen 16 mm:n filmin teippipuristimessa omin
## käsin. Peli on salissa liimauspöydän lapsena (filmipuristin.gd poyta): origo liitoskohta, +X filmin suunta, +Z pelaajaan. Vaiheet:
##   "alku"            – kumarrutaan puristimen ääreen, kerholainen vieressä.
##   "vasen" / "oikea" – filmin pää liukuu urassa (A/D tai hiiri). Palaneen pään pitää mennä terän yli ja reikien osua tappeihin:
##                       E painaa filmin tappeihin ja leikkaa. Ohi tapeista = filmi rypistyy, liian vähän = palanutta jää (hukka). Liika
##                       leikkaaminen vie kuvia: kohtaus hyppää.
##   "teippi"          – E pohjassa vetää teippiä filmin yli, A/D pitää sen suorassa. Päästä, kun pää on vihreällä.
##   "puristus"        – E pohjassa painaa kahvan alas: terät leikkaavat teipin reunat ja tapit rei'ittävät sen.
##   "kaanto"          – filmi nurin, ja teippi ja puristus toiselle puolelle.
##   "tarkistus"       – sauma valkoista kangasta vasten, kerholaisen tuomio. E: filmi projektoriin.
##   "pieleen"         – yli MAX_MISSES hukkaa: filmi ruttuun, ilta peruttu.
## Humalassa (drunk) filmi ja teippi vaeltavat käsissä. F pohjassa keskeyttää. Tulos: ok ja tulos() {"misses", "quality"}.

const F := preload("res://scripts/filmipuristin.gd")

const MAX_MISSES := 4
const TAPPI_TOL := 0.0005  # reiän sallittu etäisyys tapista (m)
const TEIPPI_OK := Vector2(0.0102, 0.0150)  # teipin pään sallittu paikka liitoksen takana (m)
const TEIPPI_VINO := 0.0022  # teipin sallittu sivuheitto (m)
const TEIPPI_PERILLA := 0.0205  # tästä teippi tarttuu runkoon
const LIUKU := Vector2(0.004, 0.026)  # filmin nopeus napautuksella ja pohjassa (m/s)
const ALKU_T := 1.5
const LASKU_T := 0.14  # filmi tappeihin
const TERA_T := [0.52, 0.66, 0.90]  # sormi painikkeella, terä ylhäällä, terä alhaalla
const ARVIO_T := 1.15
const HIERO_T := 1.15
const KAANTO_T := [0.45, 0.85, 1.35, 1.75]  # filmi ylhäällä, sormet otteessa ja kierto alkaa, nurin, kierre ulkona
const KAANTO_LOPPU := 2.25
const NOSTO_T := 1.3  # filmi kangasta vasten
const VALO := Vector3(0.0, 0.440, 0.150)  # filmin paikka tarkistuksessa

const HUUDOT := {
	"alku": [["kerholainen", "Puristin on siinä. Mulla kädet tärisee, tee sä."], ["kerholainen", "Molemmat päät siistiks, sitten teippi. Onnistuu se."], ["", "Joko se pyörii?"], ["", "Jäi just jännään kohtaan!"]],
	"vasen": [["kerholainen", "Palanut pois! Terän yli vaan reilusti."], ["kerholainen", "Reiät tappeihin, sitten vasta painat."], ["", "Ottakaa välillä vaikka dioja!"]],
	"oikea": [["kerholainen", "Sama toiselle päälle. Terä on siinä välissä."], ["", "Saako tänne valot?"]],
	"ohi": [["kerholainen", "Ei osunu reikään! Varovasti, filmi repee."], ["kerholainen", "Oota että reikä on tapin päällä."], ["", "Mitä siellä rutisee?"]],
	"jai": [["kerholainen", "Siihen jäi palanutta. Se katkee uudestaan."], ["kerholainen", "Vielä ruutu tai pari pois."]],
	"liikaa": [["kerholainen", "Älä koko kohtausta leikkaa!"], ["", "Sinne meni juoni."]],
	"siisti": [["kerholainen", "Siisti leikkaus."], ["kerholainen", "Just ruudun väliin. Hyvä."]],
	"teippi": [["kerholainen", "Teippi yli niin että molemmat reunat peittyy."], ["kerholainen", "Suoraan taakse, älä päästä sitä kiemurtelemaan."], ["", "Kahvia ois, jos kestää kauan!"]],
	"lyhyt": [["kerholainen", "Jäi lyhyeks, ei pidä. Uus pätkä."]],
	"pitka": [["kerholainen", "Nyt se on kiinni rungossa! Repäse irti."]],
	"vinossa": [["kerholainen", "Meni vinoon, mutta kyllä se pitää."]],
	"puristus": [["kerholainen", "Kahva pohjaan asti, että reiät aukee."]],
	"naks": [["kerholainen", "Noin! Reiät auki."], ["", "Kuulitteko, jotain tapahtuu!"]],
	"kaanto": [["kerholainen", "Ja toiselle puolelle sama. Yks puoli ei kestä."]],
	"hyva": [["kerholainen", "Eihän tosta näe saumaa! Pyörimään."], ["kerholainen", "Sut pitäis palkata. Paitsi ettei meillä oo rahaa."]],
	"kelpaa": [["kerholainen", "Kyllä se siitä läpi menee. Pyörimään."], ["kerholainen", "Pikkusen nytkähtää, mutta menee."]],
	"huono": [["kerholainen", "Noh. Jos se menee portista, se on ihme."], ["kerholainen", "Peukut pystyyn ja virta päälle."]],
	"pieleen": [["kerholainen", "Antaa olla. Tää kela on nyt entinen."], ["kerholainen", "Se on ihan rutussa. Perutaan ilta."]],
}

const VASEN := 0
const OIKEA := 1

var osat := {}  # filmipuristin.gd poyta()
var bot := false  # testi: syöte ohjelmasta (liike, testi_alas, press), kiinteä askel
var liike := 0.0  # testin A/D
var ok := false

var _vaihe := "alku"
var _vt := 0.0
var _misses := 0
var _s := [-1.3 * F.JAKO, 1.6 * F.JAKO]  # filmin päiden paikka (m): katkoksen alkuperäinen kohta liitoksesta
var _palo := [2.6, 2.6]  # palaneen osan pituus (ruutua)
var _n := [0, 0]  # leikattu ruutuja katkoksesta
var _liike_v := 0.0
var _hiiri := 0.0
var _vapina := 0.0
var _isku := {}  # filmin painallus: {"t", "osui", "leikattu"}
var _nosto := [0.0024, 0.0024]
var _palat: Array = []  # poisleikatut päät [solmu, nopeus, pyörintä, aika]
var _puoli := 0  # teipattu puoli 0 / 1
var _te := 0.0  # teipin pään matka huulelta (m)
var _tx := 0.0
var _tv := 0.0  # sivuvaellus
var _vetaa := false
var _teippi_t := -1.0  # hieronta
var _repi_t := -1.0  # väärä teippi irti
var _kahva := 0.0  # 0 = ylhäällä, 1 = pohjassa
var _pohjassa := 0.0
var _naks := false
var _vinot := 0
var _kuplat := [0.0, 0.0]
var _teippi: MeshInstance3D  # nauha rullalta
var _palateippi: Array = [null, null]
var _sauma: Node3D  # liitos: teippipalat kulkevat filmin mukana
var _kaanto := 0.0  # filmin kierto (rad)
var _ylos := 0.0  # filmin nosto kääntöä varten (m)
var _tark := 0.0  # 0..1: filmi urassa -> kangasta vasten
var _valotettu := false
var _syva: CameraAttributesPractical
var _hartiat := Vector3.INF
var _hartiakohde := Vector3.INF
var _ryppy := 0.0
var _rulla_kulma := 0.0
var _kortti := false


func _init() -> void:
	super()
	_rajaus = "alku"
	kumarrus = 0.10


func _start() -> void:
	super()
	_omat.siirto = SIIRTO.alku
	F.palauta(osat)
	F.katko(osat, true)
	for i in 2:
		_palo[i] = randf_range(2.2, 3.8)
		_aine(i).set_shader_parameter("palo", _palo[i])
		_aine(i).set_shader_parameter("siemen", randf_range(0.0, 40.0))
		_s[i] += randf_range(-0.35, 0.35) * F.JAKO
	_syva = CameraAttributesPractical.new()
	_syva.dof_blur_amount = 0.06
	_cam.attributes = _syva
	_cam.near = 0.05
	_teippi = MeshInstance3D.new()
	_teippi.material_override = F.teippiaine()
	_teippi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_teippi)
	_sauma = Node3D.new()
	add_child(_sauma)
	for i in 2:
		var p := F.teippipala()
		# Alapuoli (i = 1) on filmin toisella pinnalla; liitos on silloin käännetty.
		p.transform = Transform3D(Basis(Vector3.RIGHT, PI * i), Vector3(0, 0.00025 * (1.0 if i == 0 else -1.0), 0))
		p.visible = false
		_sauma.add_child(p)
		_palateippi[i] = p
	_huuda("alku", 1.0, true)


func _exit_tree() -> void:
	if is_instance_valid(osat.get("puristin")):
		F.palauta(osat)
	super()


func _aine(i: int) -> ShaderMaterial:
	return (osat.vasen if i == VASEN else osat.oikea).material_override


func tulos() -> Dictionary:
	return {"misses": _misses, "quality": laatu()}


## Turhaan leikatut ruudut: enemmän kuin yksi yli palaneen.
func _turhat() -> int:
	var n := 0
	for i in 2:
		n += maxi(0, int(_n[i]) - int(ceil(_palo[i])) - 1)
	return n


func laatu() -> float:
	return clampf(1.0 - _misses * 0.18 - _turhat() * 0.05 - _vinot * 0.08, 0.1, 1.0)


# --- Testin rajapinta ------------------------------------------------------------------------------------------------------

func press() -> void:
	_action()


func phase() -> String:
	return _vaihe


# --- Kulku --------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0
	_liike_v = 0.0
	_isku = {}
	_viesti_t = minf(_viesti_t, 0.25)  # edellisen vaiheen ohje väistyy


func _process(delta: float) -> void:
	super(1.0 / 60.0 if bot else delta)


func _mouse_moved(rel: Vector2) -> void:
	if _vaihe in ["vasen", "oikea", "teippi"]:
		_hiiri += rel.x
	else:
		super(rel)


## A/D ja hiiri: siirtymä tässä ruudussa (m).
func _siirtyma(delta: float) -> float:
	var a := liike if bot else Input.get_axis("left", "right")
	if absf(a) < 0.1:
		_liike_v = 0.0
	else:
		_liike_v = minf(1.0, _liike_v + delta / 0.7)
	var d := a * lerpf(LIUKU.x, LIUKU.y, _liike_v * _liike_v) * delta + _hiiri * 0.000045
	_hiiri = 0.0
	return d


func _peli(delta: float) -> void:
	_vt += delta
	_ryppy = maxf(0.0, _ryppy - delta * 1.6)
	# Käsien vapina: selvin päin aavistus, humalassa filmi vaeltaa.
	_vapina = (sin(_t * 2.3) * 0.6 + sin(_t * 3.9 + 1.0) * 0.4) * (0.00010 + 0.0011 * drunk)
	match _vaihe:
		"alku":
			if _vt > ALKU_T:
				_uusi("vasen")
				_sano("Vasen pää: vedä palanut osa terän yli ja reiät tappien kohdalle.", 4.5)
				_huuda("vasen", 0.6)
		"vasen", "oikea":
			_liuta(delta)
		"teippi":
			_veda(delta)
		"puristus":
			_purista(delta)
		"kaanto":
			_kaanna()
		"tarkistus":
			_tarkista()
		"pieleen":
			if _vt > 2.6:
				ok = false
				_quit()
	for i in 2:
		var kohde := 0.0024
		if _n[i] > 0 and not (_vaihe == ["vasen", "oikea"][i]):
			kohde = 0.0
		elif _vaihe == ["vasen", "oikea"][i] and not _isku.is_empty() and _isku.t < (ARVIO_T if _isku.osui else 0.3):
			kohde = 0.0 if _isku.osui else 0.0014
		_nosto[i] = move_toward(_nosto[i], kohde, delta * 0.022)


func _action() -> void:
	if _end_t >= 0.0:
		return
	match _vaihe:
		"alku":
			_vt = ALKU_T
		"vasen", "oikea":
			if _isku.is_empty() and _vt > 0.3:
				_paina_tappeihin()
		"tarkistus":
			if _kortti and _vt > NOSTO_T + 0.9:
				ok = true
				_quit()


# --- Filmin päät --------------------------------------------------------------------------------------------------------------

func _i() -> int:
	return VASEN if _vaihe == "vasen" else OIKEA


## Reikien poikkeama tapeista (m).
func _poikkeama(i: int) -> float:
	var f: float = (_s[i] + _vapina) / F.JAKO
	return (f - roundf(f)) * F.JAKO


## Ruutuja katkoksesta terään.
func _yli(i: int) -> int:
	return int(roundf(_s[i] / F.JAKO)) * (1 if i == VASEN else -1)


func _liuta(delta: float) -> void:
	var i := _i()
	if _isku.is_empty():
		var suunta := 1.0 if i == VASEN else -1.0
		var ennen: float = _s[i]
		_s[i] = clampf(ennen + _siirtyma(delta), -1.7 * F.JAKO if i == VASEN else -7.4 * F.JAKO, 7.4 * F.JAKO if i == VASEN else 1.7 * F.JAKO)
		# Leikattua päätä ei voi vetää terän taakse: se jää sormien alle.
		if _n[i] > 0 and _s[i] * suunta < _n[i] * F.JAKO:
			_s[i] = _n[i] * F.JAKO * suunta
		if absf(_s[i] - ennen) > 0.0:
			_rahina(absf(_s[i] - ennen) / maxf(delta, 0.001), delta)
		return
	var t0: float = _isku.t
	_isku.t = t0 + delta
	var t: float = _isku.t
	if t0 < LASKU_T and t >= LASKU_T:
		if _isku.osui:
			_soi("tappi", -7.0, randf_range(0.95, 1.05))
		else:
			_soi("rutina", -5.0)
			_shake = 0.25
			_ryppy = 1.0
			_hukka("ohi", "Reiät eivät osu tappeihin!")
			if _vaihe == "pieleen":
				return
	if not _isku.osui:
		if t > 0.75:
			_isku = {}
		return
	if t0 < TERA_T[0] and t >= TERA_T[0]:
		_soi("painike", -10.0)
	if t0 < TERA_T[1] and t >= TERA_T[1]:
		_leikkaa(i)
	if t >= ARVIO_T:
		_arvioi_leikkaus(i)


func _paina_tappeihin() -> void:
	var i := _i()
	if _yli(i) <= int(_n[i]):
		_sano("Filmi ei yllä terän yli. Vedä sitä %s." % ("oikealle" if i == VASEN else "vasemmalle"), 2.2)
		return
	var osui := absf(_poikkeama(i)) <= TAPPI_TOL
	_isku = {"t": 0.0, "osui": osui}
	if osui:
		_s[i] = roundf(_s[i] / F.JAKO) * F.JAKO


func _leikkaa(i: int) -> void:
	_soi("leikkuu", -4.0, randf_range(0.96, 1.04))
	_shake = maxf(_shake, 0.12)
	var ennen: int = _n[i]
	_n[i] = _yli(i)
	var m := _aine(i)
	# Irronnut pala: sama nauha, josta näkyy vain leikkauksen toinen puoli.
	var pala := MeshInstance3D.new()
	var a := m.duplicate() as ShaderMaterial
	a.set_shader_parameter("patka", 1.0)
	a.set_shader_parameter("leikkaus", float(_n[i]) * (-1.0 if i == VASEN else 1.0))
	a.set_shader_parameter("alku", float(ennen) if ennen > 0 else 0.0)
	a.set_shader_parameter("nosto", 0.0)
	pala.mesh = F.nauha(_palan_polku(i), 0.0 if i == VASEN else -0.055)
	pala.material_override = a
	pala.position = Vector3(0, 0.0004, 0)
	add_child(pala)
	var s := 1.0 if i == VASEN else -1.0
	_palat.append([pala, Vector3(s * 0.05, 0.16, 0.10), Vector3(randf_range(-6, -3), randf_range(-3, 3), -s * 5.0), 0.0])
	m.set_shader_parameter("leikattu", 1.0)
	m.set_shader_parameter("leikkaus", float(_n[i]) * (-1.0 if i == VASEN else 1.0))


static func _palan_polku(i: int) -> PackedVector3Array:
	var v := PackedVector3Array()
	for k in 12:
		v.append(Vector3(lerpf(0.0, 0.055, k / 11.0) if i == VASEN else lerpf(-0.055, 0.0, k / 11.0), 0, 0))
	return v


func _arvioi_leikkaus(i: int) -> void:
	_isku = {}
	if float(_n[i]) < _palo[i]:
		_hukka("jai", "Palanutta jäi. Vedä lisää terän yli ja leikkaa uudelleen.")
		return
	var turhat := int(_n[i]) - int(ceil(_palo[i])) - 1
	if turhat > 0:
		_huuda("liikaa", 1.0, true)
		_pop("%d kuvaa hukkaan" % turhat, Vector3(0, 0.012, -0.024), Color(1.0, 0.7, 0.4))
	else:
		_huuda("siisti", 0.7, true)
		_pop("Siisti!", Vector3(0, 0.012, -0.024), Color(0.6, 1.0, 0.55))
	if i == VASEN:
		_uusi("oikea")
		_sano("Oikea pää: palanut osa vasemmalle terän yli.", 3.6)
		_huuda("oikea", 0.35)
	else:
		_uusi("teippi")
		_uusi_teippi()
		_sano("Teippi: %s pohjassa vetää, päästä vihreällä." % _nappi("interact"), 4.0)
		_huuda("teippi", 0.7)


## Hukkayritys; yli MAX_MISSES filmi on rutussa.
func _hukka(huuto_laji: String, teksti: String) -> void:
	_misses += 1
	Sfx.palaute("virhe")
	if _misses > MAX_MISSES:
		_uusi("pieleen")
		_ryppy = 3.0
		_soi("rutina", -2.0, 0.8)
		_sano("Filmi meni ruttuun.", 3.0)
		_huuda("pieleen", 1.0, true)
		return
	_sano(teksti, 3.0)
	_huuda(huuto_laji, 1.0, true)


var _rahina_t := 0.0


func _rahina(v: float, delta: float) -> void:
	_rahina_t -= delta * clampf(v / 0.012, 0.0, 2.5)
	if _rahina_t <= 0.0:
		_rahina_t = 0.11
		_soi("liuku", -22.0, randf_range(0.9, 1.15))


# --- Teippi --------------------------------------------------------------------------------------------------------------------

## Teipin pää liitoksen kehyksessä (z) puristimen kannen kohdalla.
func _teipin_z() -> float:
	return F.HUULI.z - _te


func _uusi_teippi() -> void:
	_te = 0.0
	_tx = 0.0
	_tv = randf_range(0.0010, 0.0022) * (1.0 if randf() < 0.5 else -1.0)
	_vetaa = false
	_teippi_t = -1.0
	_repi_t = -1.0


func _veda(delta: float) -> void:
	if _repi_t >= 0.0:
		_repi_t += delta
		if _repi_t > 0.95:
			_uusi_teippi()
			_vt = 0.0
		return
	if _teippi_t >= 0.0:
		_teippi_t += delta
		if _teippi_t > HIERO_T:
			_uusi("puristus")
			_kahva = 0.0
			_pohjassa = 0.0
			_naks = false
			_sano("Puristus: paina kahva pohjaan asti, %s pohjassa." % _nappi("interact"), 3.4)
			_huuda("puristus", 0.7)
		return
	if _vt < 0.55:
		return
	if _painettu():
		if not _vetaa:
			_vetaa = true
			_soi("teippi", -9.0)
		var ennen := _te
		_te += delta * lerpf(0.016, 0.036, smoothstep(0.0, 0.02, _te))
		if int(ennen / 0.007) != int(_te / 0.007):
			_soi("teippi", -13.0, randf_range(0.85, 1.15))
		_tx += _siirtyma(delta) + (_tv + sin(_t * 2.1) * 0.0045 * drunk) * delta
		_tx = clampf(_tx, -0.008, 0.008)
		if -_teipin_z() > TEIPPI_PERILLA:
			_repi("pitka", "Teippi tarttui puristimen runkoon. Irti ja uusi pätkä.")
	elif _vetaa:
		_paasta()


func _paasta() -> void:
	var yli := -_teipin_z()
	if yli < TEIPPI_OK.x:
		_repi("lyhyt", "Teippi ei peitä filmiä. Irti ja uusi pätkä.")
	elif yli > TEIPPI_OK.y:
		_repi("pitka", "Teippiä meni rungon päälle. Irti ja uusi pätkä.")
	else:
		_teippi_t = 0.0
		_soi("tappi", -14.0, 0.7)
		var vino := absf(_tx) > TEIPPI_VINO
		_kuplat[_puoli] = 0.75 if vino else 0.06
		if vino:
			_vinot += 1
			_huuda("vinossa", 1.0, true)
			_pop("Vinossa", Vector3(0, 0.014, 0), Color(1.0, 0.75, 0.45))
		else:
			_pop("Suorassa!", Vector3(0, 0.014, 0), Color(0.6, 1.0, 0.55))


func _repi(laji: String, teksti: String) -> void:
	_repi_t = 0.0
	_soi("teippi", -6.0, 1.5)
	_hukka(laji, teksti)


# --- Puristus ja kääntö ----------------------------------------------------------------------------------------------------------

func _purista(delta: float) -> void:
	if _naks:
		_pohjassa += delta
		_kahva = 1.0 - smoothstep(0.30, 0.85, _pohjassa)
		if _pohjassa > 1.05:
			if _puoli == 0:
				_uusi("kaanto")
				_huuda("kaanto", 1.0, true)
			else:
				_uusi("tarkistus")
		return
	if _vt < 0.6:
		return
	if _painettu():
		_kahva = minf(1.0, _kahva + delta / 0.55)
		if _kahva >= 1.0:
			_pohjassa += delta
			if _pohjassa > 0.16:
				_naks = true
				_pohjassa = 0.0
				_soi("naks", -2.0)
				_shake = 0.3
				_huuda("naks", 0.8)
				_pop("Naks!", Vector3(0, 0.03, 0.03), Color(1.0, 0.9, 0.5))
				var p: MeshInstance3D = _palateippi[_puoli]
				p.visible = true
				p.position.x = _tx
				var m: ShaderMaterial = p.material_override
				m.set_shader_parameter("reiat", 1.0)
				m.set_shader_parameter("vino", _tx)
				m.set_shader_parameter("kuplat", _kuplat[_puoli])
				_te = 0.0
	else:
		if _kahva > 0.35 and _pohjassa <= 0.0:
			_sano("Pohjaan asti, muuten reiät jäävät kiinni.", 1.6)
		_pohjassa = 0.0
		_kahva = maxf(0.0, _kahva - delta / 0.4)


func _kaanna() -> void:
	_ylos = 0.042 * smoothstep(0.12, KAANTO_T[0], _vt) * (1.0 - smoothstep(KAANTO_T[3], KAANTO_LOPPU, _vt))
	_kaanto = PI * smoothstep(KAANTO_T[1], KAANTO_T[2], _vt)
	if _vt > KAANTO_LOPPU:
		_puoli = 1
		_soi("tappi", -8.0)
		_uusi("teippi")
		_uusi_teippi()
		_sano("Sama toiselle puolelle.", 2.4)


func _tarkista() -> void:
	_tark = smoothstep(0.0, NOSTO_T, _vt)
	if not _kortti and _vt > NOSTO_T + 0.25:
		_kortti = true
		var q := laatu()
		Sfx.palaute("onnistuminen")
		_huuda("hyva" if q > 0.85 else ("kelpaa" if q > 0.5 else "huono"), 1.0, true, true)


# --- Kädet ---------------------------------------------------------------------------------------------------------------------

## malli: [säde, kohta esineessä, etusormen koukistus, muut sormet, kierto (1/24 kierrosta), kääntö X:n suunnassa, kallistus, kyynärpää]
## osoitus: kehyksen -Z on etusormen suunta, +Y kynnen puoli ja origo sormenpään keskellä. Muiden kehys: +X = sormien välisen paksuuden
## suunta. Haettu testillä (liimaus_kuvat --osa=hae).
const OTTEET := {
	"osoitus": [0.012, Vector3.ZERO, [0.42, 0.4, 0.15], NYRKKI, 0, false, 0.0, Vector3(0.7, -0.6, 0.2)],
	"teippi": [0.0006, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 8, true, 1.2, Vector3(1, 0.1, 0.1)],
	"kahva": [0.006, Vector3.ZERO, [], {}, 0, false, 0.0, Vector3(1, 0.1, 0.1)],  # koukkuote varren pään yli, akseli varren poikki
	"filmi": [0.0004, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 9, true, 1.2, Vector3(1, 0.1, 0.1)],
	"filmi_v": [0.0004, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 4, false, 0.6, Vector3(1, 0.1, 0.1)],
}
const SORMENPAA := 0.0095
const KOSKETUS := 0.0142  # osoituskehyksen origo pinnasta, kun iho koskettaa

var sormi := {"filmi": [1.1, 1.0, -0.3], "filmi_v": [1.4, 0.2, -0.3], "painike": [1.1, 0.5, 0.3], "hiero": [1.4, 0.75, -0.3]}  # lasku, sivu ja kierre (rad); testi hakee


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "osoitus"


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	var o: Array = OTTEET[malli]
	if malli == "kahva":
		var q: Dictionary = _omat.ote(lr, o[0], o[1], (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0, o[7] if kyynar == Vector3.ZERO else kyynar, 0.15)
		q.pinsetti = q.rots
		return q
	if malli != "osoitus":
		return super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var s: float = g.scale
	var z := -(g.suunta as Vector3)
	var y := -(g.pehmea as Vector3)
	var kanta := Basis(y.cross(z).normalized() / s, y / s, z / s)
	var paa: Vector3 = (g.karki as Vector3) - (g.suunta as Vector3) * SORMENPAA / s
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.55), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(kanta, paa).affine_inverse()}


## Sormenpää pinnan pisteessä p (normaali ylös): lr:n puolelta tuleva sormi, ulos = rako pintaan.
func sormi_tf(lr: String, p: Vector3, mihin: String, ulos := 0.0) -> Transform3D:
	var a: Array = sormi[mihin]
	var s := 1.0 if lr == "_r" else -1.0
	var d := Vector3(-sin(a[1]) * cos(a[0]) * s, -sin(a[0]), -cos(a[1]) * cos(a[0]))
	var z := -d
	var y := (Vector3.UP - z * Vector3.UP.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z) * Basis(Vector3.BACK, float(a[2]) * s), p + Vector3.UP * (KOSKETUS + ulos))


## Filmiä liu'uttava sormi seuraa filmiä.
func _liukukohta(i: int) -> Vector3:
	var s := 1.0 if i == OIKEA else -1.0
	var x := clampf(0.060 + (_s[i] + _vapina) * s * 0.9 - 0.006, 0.030, 0.070)
	return Vector3(x * s, _nosto[i] * 0.6, 0.001)


func _filmiote(lr: String) -> Array:
	var s := 1.0 if lr == "_r" else -1.0
	var tf := filmin_ote(lr, s)
	return ["filmi" + lr, "filmi" if lr == "_r" else "filmi_v", tf, 0.38]


## Sormet filmin etureunassa: nostossa ja kierrossa vaakafilmillä, tarkistuksessa pystyfilmillä.
func filmin_ote(lr: String, s: float) -> Transform3D:
	var ulkona := smoothstep(KAANTO_T[2], KAANTO_T[3], _vt) if _vaihe == "kaanto" else 0.0
	var x := lerpf(0.060, 0.068, ulkona) if _vaihe == "kaanto" else 0.056
	if s < 0.0 and _vaihe == "kaanto":
		x -= 0.010  # projektorin jalka on heti vasemmalla: ote lähempää liitosta
	var p := Vector3(x * s, _ylos, 0.005)
	var n := Vector3.UP
	if _vaihe == "tarkistus":
		n = Vector3.UP.slerp(_valon_normaali(), _tark)
		p = Vector3(x * s, 0, 0).lerp(VALO + Vector3(x * s, 0, 0), _tark) + n.cross(Vector3.RIGHT).normalized() * -0.004
	return Transform3D(_kehys(n), p)


## Kehys, jonka +X on normaali n, +Y filmin poikki pelaajaan ja +Z filmin suunta oikealle.
static func _kehys(n: Vector3) -> Basis:
	var x := n.normalized()
	var y := x.cross(Vector3.RIGHT).normalized() * -1.0
	return Basis(x, y, x.cross(y))


func _valon_normaali() -> Vector3:
	return (_rajaukset().valo[0] - VALO).normalized()


func _kaden_kohde() -> Array:
	match _vaihe:
		"vasen":
			var alas := 0.0
			if not _isku.is_empty() and _isku.osui:
				alas = smoothstep(0.2, TERA_T[0], _isku.t) * (1.0 - smoothstep(TERA_T[2], ARVIO_T, _isku.t))
			return ["painike", "osoitus", sormi_tf("_r", F.NAPPI + Vector3(0, _painallus(), 0), "painike", 0.012 * (1.0 - alas)), 0.5]
		"oikea":
			if not _isku.is_empty() and _isku.osui and _isku.t > LASKU_T + 0.04:
				return ["painike", "osoitus", sormi_tf("_r", F.NAPPI + Vector3(0, _painallus(), 0), "painike", 0.006 * (1.0 - smoothstep(0.36, TERA_T[0], _isku.t))), 0.32]
			return ["liuku", "osoitus", sormi_tf("_r", _liukukohta(OIKEA), "filmi"), 0.34]
		"teippi":
			if _repi_t >= 0.0:
				return ["repi", "teippi", _teipin_tf().translated(Vector3(0.05, 0.05, 0.05) * smoothstep(0.0, 0.5, _repi_t)), 0.12] if _repi_t < 0.6 else []
			if _teippi_t >= 0.0:
				var u := sin(maxf(0.0, _teippi_t - 0.35) * 14.0)
				return ["hiero", "osoitus", sormi_tf("_r", Vector3(_tx + u * 0.005, 0.0005, 0.001), "hiero", 0.004 * (1.0 - smoothstep(0.2, 0.36, _teippi_t))), 0.32]
			return ["teippi", "teippi", _teipin_tf(), 0.45]
		"puristus":
			return ["kahva", "kahva", kahvan_tf(_kahva), 0.5]
		"kaanto":
			return _filmiote("_r")
		"tarkistus":
			return _filmiote("_r")
	return []


func _vasemman_kohde() -> Array:
	match _vaihe:
		"vasen":
			return ["liuku", "osoitus", sormi_tf("_l", _liukukohta(VASEN), "filmi_v"), 0.7]
		"oikea":
			return ["pito", "osoitus", sormi_tf("_l", Vector3(-0.052, _nosto[VASEN] * 0.6, 0.001), "filmi_v"), 0.4]
		"kaanto":
			return _filmiote("_l")
		"tarkistus":
			return _filmiote("_l")
	return []


## Painikkeen painuma (m).
func _painallus() -> float:
	if _isku.is_empty() or not _isku.osui:
		return 0.0
	return -0.0028 * smoothstep(TERA_T[0], TERA_T[1], _isku.t) * (1.0 - smoothstep(TERA_T[1] + 0.08, TERA_T[2], _isku.t))


## Teipin pää sormissa: nouseva kaari huulelta filmin yli.
func _teipin_paa() -> Vector3:
	var u := clampf(_te / 0.02, 0.0, 1.0)
	return Vector3(_tx, F.HUULI.y + 0.006 + 0.012 * smoothstep(0.0, 1.0, u), _teipin_z() - 0.003)


func _teipin_tf() -> Transform3D:
	var p := _teipin_paa()
	# Oikeasta reunasta, jotta sauma jää näkyviin käden vasemmalle puolelle.
	return Transform3D(_kehys(Vector3(0, 1, 0.12).normalized()), p + Vector3(0.0078, 0, 0.004))


## Kahvaote [käden kulma ylhäällä, puolessa ja alhaalla (rad X:n ympäri), sormien koukku alhaalla, nosto alhaalla (m), siirto ylhäällä (m, varren y ja z)]: käsi koukistuu
## varren pään yli ja oikenee sen päälle, kun varsi laskee. Haettu testillä.
var kahvaote := [2.356, 2.094, 1.833, 0.3, 0.012, 0.0, 0.014]
var kahvakaanto := 0.25  # käden kääntö pystyakselin ympäri: ranne irti sivurajasta (testi --osa=hartiat)


func _sormet(malli: String, o: Dictionary) -> Dictionary:
	if malli == "kahva":
		var r := Ote.osittain(_omat.hahmo, o.pinsetti, lerpf(0.92, kahvaote[3], _kahva))
		var loysa := Ote.osittain(_omat.hahmo, o.pinsetti, lerpf(0.76, kahvaote[3], _kahva))
		for i: int in r:  # nimetön jää varren reunalle: löysemmällä, ettei sormenpää painu varteen
			if _omat.hahmo.skeleton.get_bone_name(i).begins_with("ring"):
				r[i] = loysa[i]
		return r
	return super(malli, o)


## Ote kahvan päästä, kun kahva on osuuden u alhaalla. Kehys: +Y peukalon puoli (vasemmalle), kierto varren poikki kulkevan akselin ympäri.
func kahvan_tf(u: float) -> Transform3D:
	var k := Basis(Vector3.RIGHT, F.KAHVA_AUKI * (1.0 - u))
	var a: float = lerpf(kahvaote[0], kahvaote[1], u * 2.0) if u < 0.5 else lerpf(kahvaote[1], kahvaote[2], u * 2.0 - 1.0)
	return Transform3D(Basis(Vector3.UP, kahvakaanto) * Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), F.AKSELI + k * (F.KAHVA_PAA + Vector3(0, lerpf(kahvaote[5], kahvaote[4], u), kahvaote[6] * (1.0 - u))))


## Hartioiden matka vaiheen paikalleen (m): käsi ottaa kiinni vasta, kun vartalo on siirtynyt.
func hartiaero() -> float:
	return _hartiat.distance_to(_hartiakohde)


func _kadet_valmis() -> void:
	pass


# --- Esineet ----------------------------------------------------------------------------------------------------------------------

func _nayta(delta: float) -> void:
	var pur: Node3D = osat.puristin
	(pur.get_meta("painike") as Node3D).position = F.NAPPI + Vector3(0, _painallus(), 0)
	var tera := 0.0
	if not _isku.is_empty() and _isku.osui:
		tera = smoothstep(TERA_T[1] - 0.05, TERA_T[1], _isku.t) * (1.0 - smoothstep(TERA_T[1] + 0.06, TERA_T[2], _isku.t))
	(pur.get_meta("tera") as Node3D).position.y = 0.0085 * tera
	(pur.get_meta("kahva") as Node3D).rotation.x = F.KAHVA_AUKI * (1.0 - _kahva)
	_rulla_kulma = lerpf(_rulla_kulma, _te / F.RULLA_R, 1.0 - exp(-12.0 * delta))
	(pur.get_meta("rulla") as Node3D).rotation.x = -_rulla_kulma
	# Filmi: liuku, nosto, kierto ja rypistyminen.
	if _vaihe == "tarkistus":
		for i in 2:
			(osat.vasen if i == VASEN else osat.oikea).mesh = F.filmiverkko(_reitti(i))
	var ryp := _ryppy * (0.6 + 0.4 * sin(_t * 21.0))
	for i in 2:
		var m := _aine(i)
		m.set_shader_parameter("siirto", _s[i] + (_vapina if _isku.is_empty() and _vaihe == ["vasen", "oikea"][i] else 0.0))
		m.set_shader_parameter("nosto", _nosto[i] + _ylos + (0.0004 if i == OIKEA and _vaihe == "oikea" else 0.0))
		m.set_shader_parameter("kaanto", _kaanto if _vaihe == "kaanto" else (PI if _puoli == 1 and _vaihe != "tarkistus" else 0.0))
		var ulos := smoothstep(KAANTO_T[2], KAANTO_T[3], _vt) if _vaihe == "kaanto" else 1.0
		m.set_shader_parameter("vali_a", lerpf(0.020, 0.085, ulos))
		m.set_shader_parameter("vali_b", lerpf(0.052, 0.20, ulos))
		m.set_shader_parameter("ryppy", ryp if _vaihe == ["vasen", "oikea"][i] or _vaihe == "pieleen" else 0.0)
		m.set_shader_parameter("valo", _tark * 0.9)
		# Kuvat jatkuvat liitoksen yli: hukkaan leikatut ruudut näkyvät hyppynä.
		m.set_shader_parameter("kohtaus", 0.0)
	if _vaihe == "tarkistus":
		var n := Vector3.UP.slerp(_valon_normaali(), _tark)
		var z := Vector3.RIGHT.cross(n).normalized()
		# Toinen puoli on päällä: liitos on kääntynyt filmin mukana.
		_sauma.transform = Transform3D(Basis(Vector3.RIGHT, n, z) * Basis(Vector3.RIGHT, PI), VALO * _tark)
	else:
		_sauma.transform = Transform3D(Basis(Vector3.RIGHT, -(_kaanto if _vaihe == "kaanto" else PI * _puoli)), Vector3(0, _ylos + _nosto[VASEN], 0))
	for p: MeshInstance3D in _palateippi:
		(p.material_override as ShaderMaterial).set_shader_parameter("valo", _tark)
	_nayta_teippi()
	# Leikatut palat putoavat kärrylle ja siitä lattialle.
	for q: Array in _palat:
		q[3] += delta
		if q[3] < 0.12:
			continue
		var s: Node3D = q[0]
		q[1].y -= 1.6 * delta
		s.position += q[1] * delta
		s.rotation += q[2] * delta
		s.visible = q[3] < 1.1


## Filmin reitti tarkistuksessa: urasta silmien eteen, päät roikkuvat käsistä.
func _reitti(i: int) -> Array:
	var r := F.reitti(i == OIKEA)
	var pts: Array = r[0]
	var si: int = r[1]
	# Filmi on nurin (kaanto): uran osuus kääntyy kangasta vasten, ja kierre on urasta ulkona kuten varjostimessa.
	var z := Vector3.RIGHT.cross(Vector3.UP.slerp(_valon_normaali(), _tark)).normalized() * -1.0
	var s := 1.0 if i == OIKEA else -1.0
	var uusi := []
	for k in pts.size():
		var u: float = absf(k - si)
		var p: Vector3 = pts[k][0]
		var x := p.x
		var kohde: Vector3
		if (k - si) * s <= 0 or absf(x) < 0.079:
			kohde = VALO + Vector3(x, 0, 0)
		else:
			var w := clampf((u - absf(_viimeinen(pts, si, s) - si)) / 5.0, 0.0, 1.0)
			kohde = (VALO + Vector3(s * 0.10, -0.03, 0)).lerp(p, w * w) + Vector3(s * 0.05 * sin(w * PI), 0, 0)
		var sivu := z
		if (k - si) * s > 0 and absf(x) >= 0.079:
			var t: Vector3 = ((pts[mini(k + 1, pts.size() - 1)][0] as Vector3) - (pts[maxi(k - 1, 0)][0] as Vector3)).normalized()
			var w := clampf((u - absf(_viimeinen(pts, si, s) - si)) / 5.0, 0.0, 1.0)
			sivu = (pts[k][1] as Vector3).rotated(t, PI * (1.0 - smoothstep(0.0, 1.0, w)))
		uusi.append([p.lerp(kohde, _tark), sivu])
	return [uusi, si]


## Reitin viimeinen piste urassa.
static func _viimeinen(pts: Array, si: int, s: float) -> int:
	var k := si
	while k + int(s) >= 0 and k + int(s) < pts.size() and absf((pts[k + int(s)][0] as Vector3).x) < 0.079:
		k += int(s)
	return k


func _nayta_teippi() -> void:
	var nakyy := _vaihe != "tarkistus" and _vaihe != "pieleen"
	_teippi.visible = nakyy
	if not nakyy:
		return
	# Rullan päältä huulelle ja siitä sormiin; hierottuna filmin pintaan.
	var ylin := F.RULLA + Vector3(0, F.RULLA_R + 0.0002, 0)
	var pts := [ylin + Vector3(0, -0.0012, 0.006), ylin, F.HUULI + Vector3(0, 0.0004, 0.002)]
	var x := Vector3.RIGHT
	if _vaihe == "teippi" and (_te > 0.0 or _vetaa) and _repi_t < 0.55:
		var paa := _teipin_paa()
		if _repi_t >= 0.0:
			paa += Vector3(0.05, 0.05, 0.05) * smoothstep(0.0, 0.5, _repi_t)
		if _teippi_t >= 0.0:
			var u := smoothstep(0.0, 0.30, _teippi_t)
			var pinta := 0.0005
			pts.append(Vector3(_tx * 0.6, lerpf(0.0085, 0.0040, u), 0.0145))
			pts.append(Vector3(_tx, lerpf(paa.y * 0.8, pinta, u), 0.0070))
			pts.append(Vector3(_tx, lerpf(paa.y, pinta, u), 0.0))
			pts.append(Vector3(_tx, lerpf(paa.y, pinta, u), -0.0080))
			pts.append(Vector3(_tx, lerpf(paa.y, 0.0021, u), _teipin_z()))
		else:
			pts.append((pts[-1] as Vector3).lerp(paa, 0.5) + Vector3(0, 0.0015, 0))
			pts.append(paa)
	elif _vaihe == "puristus" and not _naks:
		pts.append(Vector3(_tx * 0.6, 0.0040, 0.0145))
		pts.append(Vector3(_tx, 0.0005, 0.0070))
		pts.append(Vector3(_tx, 0.0005, -0.0080))
		pts.append(Vector3(_tx, 0.0021, _teipin_z()))
	else:
		pts.append(F.HUULI + Vector3(0, 0.0010, -0.004))  # pää odottaa huulella
	var l := []
	for p: Vector3 in pts:
		l.append([p, x])
	var q := F.sileaksi(l, 5)
	_teippi.mesh = F.nauha(q[0], 0.0, q[1], F.TEIPPI)
	(_teippi.material_override as ShaderMaterial).set_shader_parameter("kuplat", _kuplat[_puoli] if _teippi_t >= 0.0 or _vaihe == "puristus" else 0.0)


# --- Kamera ---------------------------------------------------------------------------------------------------------------------

## Hartioiden siirto kuvakulmittain (katseen kehys): lähikuvassa silmä on puristimen päällä, mutta kädet tulevat seisovalta pelaajalta.
var SIIRTO := {"alku": Vector3(0, 0.10, 0.06), "filmi": Vector3(0, 0.20, 0.12), "teippi": Vector3(0.10, 0.20, 0.12), "kahva": Vector3(-0.05, 0.34, 0.10),
	"kaanto": Vector3(0.10, 0.10, 0.06), "valo": Vector3(0, 0.10, 0.06)}


func _rajaukset() -> Dictionary:
	return {
		"alku": [Vector3(0.22, 0.66, 0.70), Vector3(-0.38, 0.26, -0.15), 66.0],
		"filmi": [Vector3(0.0, 0.205, 0.155), Vector3(0, 0, 0.003), 15.5],
		"teippi": [Vector3(-0.150, 0.170, 0.130), Vector3(0.002, 0.004, 0.010), 23.0],
		"kahva": [Vector3(-0.11, 0.25, 0.32), Vector3(0.012, 0.066, 0.01), 42.0],
		"kaanto": [Vector3(0.0, 0.215, 0.19), Vector3(0, 0.014, 0), 25.0],
		"valo": [VALO + Vector3(0.0, 0.005, 0.235), VALO + Vector3(0.0, 0.0, 0.0), 26.0],
	}


func _kuvakulma() -> Array:
	match _vaihe:
		"alku":
			_rajaus = "alku" if _vt < ALKU_T - 0.45 else "filmi"
		"vasen", "oikea":
			_rajaus = "filmi"
		"teippi":
			_rajaus = "teippi"
		"puristus":
			_rajaus = "kahva" if not _naks or _pohjassa < 0.8 else "teippi"
		"kaanto":
			_rajaus = "kaanto"
		"tarkistus":
			_rajaus = "valo"
			var a: Array = _rajaukset().kaanto
			var b: Array = _rajaukset().valo
			var u := smoothstep(0.0, NOSTO_T, _vt + 0.3)  # kamera hieman filmin edellä, koska se seuraa pehmeästi
			return [(a[0] as Vector3).lerp(b[0], u), Vector3(0, 0.004, 0).lerp(b[1], u), b[2]]
		"pieleen":
			_rajaus = "alku" if _vt > 0.9 else "teippi"
	return _rajaukset()[_rajaus]


func _update_camera(delta: float) -> void:
	super(delta)
	# Hartiat liikkuvat uuteen paikkaan kameraa nopeammin, jotta käsi yltää esineeseen jo kameran vielä siirtyessä.
	var k := _omat.katse()
	var kohde: Vector3 = (_kuvakulma()[0] as Vector3) + k * (SIIRTO[_rajaus] as Vector3)
	_hartiakohde = kohde
	_hartiat = kohde if _hartiat == Vector3.INF else _hartiat.lerp(kohde, 1.0 - exp(-13.0 * delta))
	_omat.siirto = k.inverse() * (_hartiat - eye)
	if _syva == null:
		return
	# Lähikuvassa sali pehmenee puristimen takana.
	_syva.dof_blur_far_enabled = _rajaus != "alku"
	_syva.dof_blur_far_distance = 0.42 if _rajaus != "valo" else 0.5
	_syva.dof_blur_far_transition = 0.5
	_syva.dof_blur_amount = 0.05


func _huudot() -> Dictionary:
	return HUUDOT


func _aanitaulu() -> Dictionary:
	return {
		"tappi": [[[1900.0, 0.22, 70.0], [3100.0, 0.10, 95.0]], 0.35, 130.0, 0.09],
		"painike": [[[520.0, 0.25, 60.0], [1240.0, 0.15, 80.0]], 0.3, 120.0, 0.1],
		"leikkuu": [[[2600.0, 0.22, 30.0], [3900.0, 0.16, 38.0], [820.0, 0.25, 55.0]], 0.8, 70.0, 0.22],
		"rutina": [[[340.0, 0.06, 20.0]], 0.9, 14.0, 0.32],
		"liuku": [[[1500.0, 0.03, 40.0]], 0.5, 46.0, 0.09],
		"teippi": [[[240.0, 0.08, 14.0]], 0.8, 11.0, 0.3],
		"naks": [[[190.0, 0.5, 26.0], [1350.0, 0.3, 42.0], [2700.0, 0.16, 60.0]], 0.9, 48.0, 0.3],
	}


# --- Käyttöliittymä ----------------------------------------------------------------------------------------------------------------

func _peli_kesken() -> bool:
	return _vaihe != "tarkistus"


func _ohjeteksti() -> String:
	var e := Settings.cap("interact")
	var f := "   %s lopeta" % Lopetus.cap()
	var ad := Settings.pair("left", "right")
	match _vaihe:
		"vasen", "oikea":
			return "[Hiiri sivulle] tai %s liu'uta filmiä   %s tappeihin ja leikkaa" % [ad, e] + f
		"teippi":
			return "%s pohjassa vetää, päästä vihreällä   [Hiiri sivulle] tai %s suorista" % [e, ad] + f
		"puristus":
			return "%s pohjassa painaa kahvan" % e + f
		"tarkistus":
			return "%s filmi projektoriin" % e if _kortti and _vt > NOSTO_T + 0.9 else ""
	return f.strip_edges() if _vaihe != "pieleen" else ""


func _tilanne() -> String:
	var h := "   hukkaa %d / %d" % [_misses, MAX_MISSES] if _misses > 0 else ""
	match _vaihe:
		"vasen":
			return "Vasen filminpää" + h
		"oikea":
			return "Oikea filminpää" + h
		"teippi":
			return ("Teippi, etupuoli" if _puoli == 0 else "Teippi, takapuoli") + h
		"puristus":
			return "Leikkaus ja rei'itys" + h
		"kaanto":
			return "Filmi nurin" + h
		"tarkistus":
			return "Tarkistus kangasta vasten"
	return ""


func _hud_esteet(s: Vector2) -> Array:
	match _vaihe:
		"alku", "pieleen":
			if not isanta.has("solmu") or not is_instance_valid(isanta.solmu):
				return []
			var suu := _suu(isanta.solmu)
			return [Huutelu.este(_cam, [suu + Vector3(-0.11, 0.2, 0), suu + Vector3(0.11, -0.08, 0)], 8.0, s)]
		"tarkistus":
			return [Huutelu.este(_cam, [to_global(VALO + Vector3(-0.07, 0.012, 0)), to_global(VALO + Vector3(0.07, -0.03, 0))], 10.0, s)]
	return [Rect2(s.x * 0.24, 120, s.x * 0.52, s.y - 230)]


const VIHREA := Color(0.42, 0.95, 0.4)
const ORANSSI := Color(1.0, 0.62, 0.22)


func _piirra_peli(ci: Control, s: Vector2, f: Font, vaalea: Color, esteet: Array) -> void:
	match _vaihe:
		"vasen", "oikea":
			if _isku.is_empty() and _rajaus == "filmi" and _vt > 0.35:
				_piirra_kohdistus(ci, f)
		"teippi":
			if _teippi_t < 0.0 and _repi_t < 0.0 and _vt > 0.4:
				_piirra_teippialue(ci)
		"tarkistus":
			if _kortti:
				_piirra_kortti(ci, s, f, esteet)


## Terän kohta ja tapit: vihreä, kun palanut osa on terän yli ja reiät ovat tappien päällä.
func _piirra_kohdistus(ci: Control, f: Font) -> void:
	var i := _i()
	var puhdas: bool = float(_yli(i)) >= _palo[i]
	var osuu := absf(_poikkeama(i)) <= TAPPI_TOL
	var a := _ruudulla(Vector3(0, 0.002, -0.0098))
	var b := _ruudulla(Vector3(0, 0.002, 0.0098))
	var c := VIHREA if puhdas else ORANSSI
	ci.draw_line(a, b, Color(0, 0, 0, 0.55), 5.0, true)
	ci.draw_dashed_line(a, b, c, 2.5, 7.0)
	var kolmio := PackedVector2Array([a + Vector2(0, -3), a + Vector2(-8, -17), a + Vector2(8, -17)])
	ci.draw_colored_polygon(kolmio, c)
	ci.draw_string_outline(f, a + Vector2(-60, -24), "TERÄ", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, 6, Color(0, 0, 0, 0.7))
	ci.draw_string(f, a + Vector2(-60, -24), "TERÄ", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, c)
	var s := -1.0 if i == VASEN else 1.0
	for t: float in [1.5, 2.5]:
		for sz: float in [-1.0, 1.0]:
			var p := _ruudulla(Vector3(t * s * F.JAKO, 0.0018, sz * F.REIKA_Z))
			ci.draw_arc(p, 11.0, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 5.0, true)
			ci.draw_arc(p, 11.0, 0.0, TAU, 24, VIHREA if osuu else Color(1, 1, 1, 0.8), 2.5, true)


## Vihreä alue liitoksen takana, johon teipin pään pitää osua, ja teipin pää kannen pinnassa.
func _piirra_teippialue(ci: Control) -> void:
	var y := 0.0018
	var q := PackedVector2Array([_ruudulla(Vector3(-0.0115, y, -TEIPPI_OK.x)), _ruudulla(Vector3(0.0115, y, -TEIPPI_OK.x)), _ruudulla(Vector3(0.0115, y, -TEIPPI_OK.y)), _ruudulla(Vector3(-0.0115, y, -TEIPPI_OK.y))])
	var sisalla := -_teipin_z() >= TEIPPI_OK.x and -_teipin_z() <= TEIPPI_OK.y
	ci.draw_colored_polygon(q, Color(VIHREA, 0.55 if sisalla else 0.32))
	q.append(q[0])
	ci.draw_polyline(q, Color(0, 0, 0, 0.45), 4.0, true)
	ci.draw_polyline(q, VIHREA, 2.0, true)
	if _te <= 0.0:
		return
	var vino := absf(_tx) > TEIPPI_VINO
	var a := _ruudulla(Vector3(_tx - 0.0095, y, _teipin_z()))
	var b := _ruudulla(Vector3(_tx + 0.0095, y, _teipin_z()))
	var c := VIHREA if sisalla and not vino else (ORANSSI if vino else Color(1.0, 0.93, 0.6))
	ci.draw_line(a, b, Color(0, 0, 0, 0.6), 7.0, true)
	ci.draw_line(a, b, c, 3.5, true)


static func _tahdet(q: float) -> String:
	var n := clampi(int(roundf(q * 5.0)), 1, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)


func _piirra_kortti(ci: Control, s: Vector2, f: Font, esteet: Array) -> void:
	var rivit: Array = []
	if _turhat() > 0:
		rivit.append("Kohtaus hyppää: %d kuvaa hukassa" % _turhat())
	if _vinot > 0:
		rivit.append("Teippi vinossa" if _vinot == 1 else "Teippi vinossa molemmin puolin")
	if _misses > 0:
		rivit.append("Hukkayrityksiä %d" % _misses)
	if rivit.is_empty():
		rivit.append("Saumaa ei näe kankaalta")
	var w := 380.0
	var r := Rect2(s.x / 2.0 - w / 2.0, s.y * 0.66, w, 92.0 + 24.0 * rivit.size())
	MG.box(ci, r, Color(0.97, 0.93, 0.8, 0.96), 10, 6, Color(0.42, 0.3, 0.16), 3)
	ci.draw_string(f, r.position + Vector2(0, 32), "Sauma valmis", HORIZONTAL_ALIGNMENT_CENTER, w, 21, Color(0.2, 0.13, 0.07))
	ci.draw_string(f, r.position + Vector2(0, 68), _tahdet(laatu()), HORIZONTAL_ALIGNMENT_CENTER, w, 32, Color(0.8, 0.5, 0.08))
	for i in rivit.size():
		ci.draw_string(f, r.position + Vector2(0, 94 + 24 * i), str(rivit[i]), HORIZONTAL_ALIGNMENT_CENTER, w, 17, Color(0.36, 0.26, 0.16))
	esteet.append(r)
