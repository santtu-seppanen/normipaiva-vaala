extends "res://scripts/kasipeli.gd"
## Klaffipöytä pelimaailmassa: retkipöytä (retkipoyta.gd) pystytetään pelaajan eteen siihen, missä hän on, ja pelaaja istahtaa sen ääreen.
## Askartelu on Minecraft-tyyppinen: maalarinteipistä tehty 3×3-ruudukko, jossa muoto ratkaisee (reseptit.gd). Säännöt ovat ennallaan.
##   "auki"   – salkku taittuu pöydäksi, tavarat repusta pöydälle.
##   "peli"   – osoitin liikkuu tavarasta ja ruudusta toiseen (liikenäppäimet tai hiiri). E ottaa käteen tai laskee kädestä, Q palauttaa kädessä
##              olevan tai tyhjentää ruudukon. Kun muoto täsmää, E huivin kohdalla vetää huivin ruudukon yli: naps, ja valmis nippu on alla.
##   "kasaan" – pöytä taittuu salkuksi, ja peli loppuu (F tai Esc).
## Solmun kehys: levyn pinta y = 0, +Z pelaajaan. etsi_paikka() hakee vapaan paikan pelaajan ympäriltä.

const Poyta := preload("res://scripts/retkipoyta.gd")
const Tavarat := preload("res://scripts/klaffi_tavarat.gd")
const Esineet := preload("res://scripts/klaffi_esineet.gd")
const Reseptit := preload("res://scripts/reseptit.gd")

const HUUDOT := {
	"alku": [["", "Tuleeko tähän kahvitarjoilu?"], ["", "Kirppiskö täällä aukeaa?"], ["", "Tuommonen pöytä oli meilläkin. Jäi Rokualle."], ["", "Onko sulla lupa pitää torikauppaa?"]],
	"mietti": [["", "Pelaatko sinä ristinollaa ittees vastaan?"], ["", "Kauanko tuossa menee? Pelkkä teippaus."], ["", "Muija pelaa samannäköistä tietokoneella."]],
	"vaara": [["", "Ei tuosta mittään tule."], ["", "Käännä se. Tai älä. En minä tiiä."], ["", "Katso siitä vihkosta."]],
	"taika": [["", "Taikuriksiko sitä on ruvettu?"], ["", "Nyt se kaivaa sieltä jäniksen."], ["", "Simsalabim! Sano se ääneen, muuten ei toimi."]],
	"valmis": [["", "Mihin ne muut hävis?"], ["", "Tee uuestaan, en kerenny kattoa."], ["", "Kyllä minä sen näin. Hihassa on."]],
}
var OTTEET := {
	# Peukalo pakkauksen etureunassa, sormet takareunassa, viereiset ruudut ja pinot väistäen (klaffi_kuvat --osa=hieno, mitattu verkosta)
	"esine": [0.0203, Vector3(-0.0152, 0.0054, -0.0015), [0.773, 0.100, 0.050], {"middle": [0.405, 0.504, 0.303], "ring": [0.465, 0.500, 0.300], "pinky": [0.507, 0.396, 0.237]},
		12.4428, true, -0.0934, Vector3(0.8, 0.35, 0.25)],
	"reuna": [0.0235, Vector3.ZERO, [0.55, 0.60, 0.30], LOYSA, 4.0, true, 1.0, Vector3(0.9, -0.2, 0.2)],
	"reuna_vasen": [0.0235, Vector3.ZERO, [0.55, 0.60, 0.30], LOYSA, 9.0, false, 1.57, Vector3(0.3, -1.0, 0.1)],
	"liina": [0.0020, Vector3(0, -0.012, 0), [0.45, 0.50, 0.20], LOYSA, 7.0, true, 0.5, Vector3(0.9, 0.0, 0.6)],
	"osoitus": [0.012, Vector3.ZERO, [0.24, 0.2, 0.08], NYRKKI, 0, false, 0.0, Vector3(0.9, -0.4, 0.2)],
	"lepo": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, 0.9, 0.1)],
}
const SORMENPAA := 0.0095
var lepokasi := {"korkeus": 0.0354, "nokka": 0.30, "kallistus": 0.0145, "sormet": 0.97, "peukalo": 0.0, "x": -0.300, "z": 0.170, "kaanto": -0.41}

const PINO_X := 0.145  # tavaroiden paikat pöydän oikealla puolella
const PINO_VALI := 0.105  # sormet mahtuvat pinojen väliin
const PINO_RIVIT := [-0.022, 0.070, -0.114, 0.162, -0.206]
const NAKYVIA := 2  # pinossa enintään (loput lapussa): viereinen pino ei nouse sormien tielle

const TARTTUU := 0.26  # kädet ovat levyn reunoilla ennen kuin se liikkuu (s)
const AUKI := 2.0  # pöydän avaus (s)
const JAKO := 0.075  # tavaran väli, kun reppu tyhjennetään pöydälle
const TAITTO := 0.46  # taitto alkaa, kun tavarat on kerätty ja kädet ovat reunoilla
const KASAAN := 1.45
const HARTIAT := Vector3(0.0, 0.0, 0.0)  # selkä nojaa pöydän ylle: rintakehä ei näy kuvassa (klaffi_kuvat --osa=vartalo)
const SELKA := 1.15

var game: Node  # main.gd (tai testin korvike): _craft_items, _craft_stock, _craft_do, _craft_learn, craft_known, LAAKE_JATKO_MAX
var jalat := Vector2.ZERO  # jalkojen lisämitta (vasen, oikea) maaston mukaan
var varjomaa := false  # tarkalla näyttämöllä (tarkka_nayttamo.gd) maa on taustakuvassa: varjot piirretään erilliselle pinnalle
var bot := false  # testi: kiinteä askel ja syöte ohjelmasta
var askel := 1.0 / 60.0

var _vaihe := "auki"
var _vt := 0.0
var _cells: Array = ["", "", "", "", "", "", "", "", ""]
var _held := ""
var _teko := {}  # käden työ: {"laji": "ota" | "laita" | "taika", "t", ...}
var _jono: Array = []  # odottavat työt (Callable)
var _kohde := {}  # osoittimen kohde: {"laji": "pino" | "ruutu" | "huivi" | "vihko", "i", "p", "k"}
var _kohta := Vector2(0.145, -0.11)
var _toisto := {}
var _pinot := {}  # avain -> {"solmu", "lappu", "paikka" (Vector3), "n"}
var _paikat: Array = []  # pinon paikka -> avain
var _solmut: Array = [null, null, null, null, null, null, null, null, null]
var _kasi: Node3D  # kädessä oleva tavara
var _kasi_k := Vector3.ZERO  # sen mitat
var _hover := Vector3.INF
var _p: Dictionary
var _vihko: Dictionary
var _huivi: MeshInstance3D
var _huivi_nyt := ""
var _nippu: Node3D
var _mietti := 9.0
var _viime_osuma := false
var _jaettu := 0


func _init() -> void:
	super()
	_rajaus = "kyykky"
	kumarrus = 1.0
	huojunta = 0.10


func _start() -> void:
	super()
	_omat.siirto = HARTIAT
	_omat.kallistus_max = SELKA
	_omat.kaanto = 0.0
	_p = Poyta.rakenna(self)
	Esineet.ruudukko(_p)
	Poyta.avaa(_p, 0.0, jalat)
	if varjomaa:
		_tee_varjomaa()
	_vihko = Esineet.vihko(self)
	_huivi = Esineet.huivi(self)
	_huivin_muoto(Esineet.LEPO_TAKA, Esineet.LEPO_ETU, [])
	_vihko.solmu.visible = false
	_huivi.visible = false
	_lisavalo(Vector3(-0.20, 0.75, 0.40), 0.45)
	game._craft_learn()
	_paivita_vihko()
	Sfx.play("cloth", -8.0, 0.8)
	_huuda("alku", 0.9, true)


const VARJO_SHADER := "shader_type spatial;
render_mode blend_mix, depth_draw_never, ambient_light_disabled, specular_disabled, fog_disabled, cull_disabled;
varying float reuna;
void vertex() { vec2 q = abs(UV - 0.5) * 2.0; reuna = 1.0 - smoothstep(0.72, 1.0, max(q.x, q.y)); }
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float valo = clamp(dot(LIGHT_COLOR, vec3(0.333)) * 0.6, 0.0, 1.0);
		ALPHA = max(ALPHA, (1.0 - ATTENUATION) * 0.62 * valo * reuna);
	}
}"

## Näkymätön maanpinta, johon piirtyvät vain pöydän ja pelaajan varjot.
func _tee_varjomaa() -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(3.4, 3.0)
	q.subdivide_width = 24
	q.subdivide_depth = 24
	m.mesh = q
	var sh := Shader.new()
	sh.code = VARJO_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, -Poyta.KORKEUS - (jalat.x + jalat.y) / 2.0 + 0.004, 0)
	m.rotation.z = atan2(jalat.x - jalat.y, 2.0 * Poyta.JALKA_X)
	add_child(m)


# --- Paikka maailmassa ------------------------------------------------------------------------------------------------------------

const ETAISYYS := 0.62  # pöydän keskikohta pelaajasta

## Vapaa paikka pöydälle kävelijän w ympäriltä: {"tf": Transform3D (levyn pinta), "jalat": Vector2} tai {}. Ensin siinä, missä hän seisoo,
## katseen suunnasta alkaen, sitten askeleen tai pari sivummalla (ahdas huone, puun juuri). syyt: hylkäysten määrät testille.
static func etsi_paikka(w: CollisionObject3D, eteen: Vector3, syyt := {}) -> Dictionary:
	var tila := w.get_world_3d().direct_space_state
	var maa := _maa(tila, w, w.global_position, 1.2)
	_lattia = NAN
	if is_nan(maa):  # sisätilan lattialla ei ole törmäystä (player_walker.gd): se on kävelijän jalkojen tasalla
		maa = w.global_position.y
		_lattia = maa
	var oma := Vector3(w.global_position.x, maa, w.global_position.z)
	eteen.y = 0.0
	eteen = eteen.normalized() if eteen.length() > 0.01 else Vector3.FORWARD
	var p := _paikka_tasta(tila, w, oma, eteen, syyt)
	if not p.is_empty():
		return p
	for sade: float in [0.6, 1.2, 1.8]:
		for i in 8:
			var q := oma + eteen.rotated(Vector3.UP, ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0) * TAU / 8.0) * sade
			var y := _maa(tila, w, q, 0.6)
			if is_nan(y) or absf(y - maa) > 0.35 or not _alueella(w, q, Basis().scaled(Vector3.ONE * 0.01)):
				continue
			q.y = y
			if not tila.intersect_ray(PhysicsRayQueryParameters3D.create(oma + Vector3(0, 0.9, 0), q + Vector3(0, 0.9, 0), 0xFFFFFFFF, [w.get_rid()])).is_empty():
				continue
			if _tormaa(tila, w, Transform3D(Basis(), q + Vector3(0, 0.95, 0)), Vector3(0.44, 1.1, 0.44)):
				continue
			p = _paikka_tasta(tila, w, q, eteen, syyt)
			if not p.is_empty():
				return p
	return {}


## Pöytä kohdassa q seisovan eteen: 16 suuntaa.
static func _paikka_tasta(tila: PhysicsDirectSpaceState3D, w: CollisionObject3D, q: Vector3, eteen: Vector3, syyt: Dictionary) -> Dictionary:
	var hylkaa := func(syy: String) -> void: syyt[syy] = int(syyt.get(syy, 0)) + 1
	for i in 16:
		var d := eteen.rotated(Vector3.UP, ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0) * TAU / 16.0)
		var b := Basis(Vector3.UP.cross(-d), Vector3.UP, -d)  # +Z pelaajaan
		var k := q + d * ETAISYYS
		var y := []
		for s: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			y.append(_maa(tila, w, k + b * Vector3(s.x * Poyta.JALKA_X, 0, s.y * (Poyta.KOKO.z / 2.0 - 0.03)), 0.6))
		if not _alueella(w, k, b):
			hylkaa.call("alue")
			continue
		if y.any(func(v: float) -> bool: return is_nan(v) or absf(v - q.y) > 0.22):
			hylkaa.call("korkeus")
			continue
		var va: float = minf(y[0], y[1])
		var oi: float = minf(y[2], y[3])
		if absf(y[0] - y[1]) > 0.09 or absf(y[2] - y[3]) > 0.09 or absf(va - oi) > 0.16:
			hylkaa.call("kaltevuus")
			continue
		var taso: float = (y as Array).max()
		if _tormaa(tila, w, Transform3D(b, Vector3(k.x, taso + 0.22 + 0.40, k.z)), Vector3(Poyta.KOKO.x + 0.04, 0.80, Poyta.KOKO.z)):
			hylkaa.call("este")
			continue
		if not tila.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.1, 0), Vector3(k.x, taso + 0.9, k.z), 0xFFFFFFFF, [w.get_rid()])).is_empty():
			hylkaa.call("seinä")
			continue
		var kesk := (va + oi) / 2.0
		return {"tf": Transform3D(b, Vector3(k.x, kesk + Poyta.KORKEUS, k.z)), "jalat": Vector2(kesk - va, kesk - oi)}
	return {}


static func _tormaa(tila: PhysicsDirectSpaceState3D, w: CollisionObject3D, tf: Transform3D, koko: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = koko
	q.shape = bx
	q.transform = tf
	q.exclude = [w.get_rid()]
	return not tila.intersect_shape(q, 1).is_empty()


static func _maa(tila: PhysicsDirectSpaceState3D, w: CollisionObject3D, p: Vector3, vara: float) -> float:
	var r := tila.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, minf(vara, 0.6), 0), p - Vector3(0, vara, 0), 0xFFFFFFFF, [w.get_rid()]))
	return (r.position as Vector3).y if not r.is_empty() else _lattia


static var _lattia := NAN  # tasainen lattia ilman törmäystä, muuten NAN


## Sisätilan kävelyalueet (player_walker.gd bounds, vanhemman kehyksessä) rajaavat myös pöydän: ei oviaukkoon eikä kalusteen paikalle.
static func _alueella(w: Node3D, k: Vector3, b: Basis) -> bool:
	var alueet: Variant = w.get("bounds")
	if not alueet is Array or (alueet as Array).is_empty() or not w.get_parent() is Node3D:
		return true
	for s: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1), Vector2.ZERO]:
		var p: Vector3 = (w.get_parent() as Node3D).to_local(k + b * Vector3(s.x * Poyta.JALKA_X, 0, s.y * Poyta.KOKO.z / 2.0))
		if not (alueet as Array).any(func(r: Rect2) -> bool: return r.grow(-0.02).has_point(Vector2(p.x, p.z))):
			return false
	return true


# --- Säännöt ----------------------------------------------------------------------------------------------------------------------

## Tavaraa vielä pinossa: varasto ilman ruudukossa ja kädessä olevia.
func _avail(key: String) -> int:
	return game._craft_stock(key) - _cells.count(key) - (1 if _held == key else 0)


func _match() -> Dictionary:
	return Reseptit.find(_cells, game.LAAKE_JATKO_MAX)


func _item_name(key: String) -> String:
	var n: String = Reseptit.NAMES.get(Reseptit.base(key), key)
	return n + (" %d %%" % roundi(100.0 * pow(0.5, Reseptit.tier(key))) if Reseptit.tier(key) > 0 else "")


# --- Kulku ------------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0


func phase() -> String:
	return _vaihe


## Testille: käsi on työssä tai pöytä liikkeessä.
func kiireinen() -> bool:
	return _vaihe != "peli" or not _teko.is_empty() or not _jono.is_empty()


func _process(delta: float) -> void:
	super(askel if bot else delta)


## F pohjassa taittaa ensin pöydän kasaan; sen jälkeen painallus lopettaa heti.
func _peli_kesken() -> bool:
	return _vaihe != "kasaan"


func _quit() -> void:
	if _vaihe == "kasaan":
		super()
		return
	_uusi("kasaan")
	_viesti_t = 0.0
	_teko = {}
	_jono.clear()
	Sfx.play("cloth", -8.0, 1.2)


func _action() -> void:
	if _vaihe == "auki":
		_vt = maxf(_vt, AUKI)
		return
	if _vaihe != "peli" or _kohde.is_empty() or _jono.size() > 1:
		return
	_mietti = 14.0
	var k := _kohde.duplicate()
	match str(k.laji):
		"pino":
			if _held != "" or str(_teko.get("laji", "")) == "ota":
				_jono.append(_palauta)
			elif _avail(k.i) > 0:
				_jono.append(_ota_pinosta.bind(k.i))
		"ruutu":
			if _held != "" or str(_teko.get("laji", "")) == "ota":
				_jono.append(_laita_ruutuun.bind(k.i))
			elif _cells[k.i] != "":
				_jono.append(_ota_ruudusta.bind(k.i))
		"huivi":
			if _held != "":
				_jono.append(_palauta)
			_jono.append(_taika)
		"vihko":
			_soi("paperi", -8.0, 1.2)


func _alt_action() -> void:
	if _vaihe != "peli" or not _jono.is_empty():
		return
	if _held != "":
		_jono.append(_palauta)
		return
	for i in 9:
		if _cells[i] != "":
			_jono.append(_ota_ruudusta.bind(i))
			_jono.append(_palauta)


func _peli(delta: float) -> void:
	_vt += delta
	match _vaihe:
		"auki":
			_avaus(delta)
		"peli":
			_siirra(delta)
			_tee(delta)
			_mietti -= delta
			if _mietti <= 0.0:
				_mietti = randf_range(16.0, 24.0)
				_huuda("mietti", 0.7)
		"kasaan":
			_kasaan(delta)


func _hetki(t: float, delta: float) -> bool:
	return _vt >= t and _vt - delta < t


## Pöydän avautuminen nyt: 0 salkku, 1 pöytä.
func _aste() -> float:
	if _vaihe == "auki":
		return clampf((_vt - TARTTUU) / (AUKI - TARTTUU), 0.0, 1.0)
	return 1.0 - clampf((_vt - TAITTO) / (KASAAN - TAITTO), 0.0, 1.0) if _vaihe == "kasaan" else 1.0


func _avaus(delta: float) -> void:
	Poyta.avaa(_p, _aste(), jalat)
	for q: Array in [[0.24, "salpa", 0.0, 1.0], [1.20, "kolahdus", -4.0, 1.1], [1.60, "salpa", -3.0, 0.8], [1.95, "kolahdus", 0.0, 0.8]]:
		if _hetki(q[0], delta):
			_soi(q[1], q[2], q[3])
			if q[1] == "kolahdus":
				_shake = 0.12
	if _vt < AUKI:
		return
	if not _vihko.solmu.visible:
		_vihko.solmu.visible = true
		_huivi.visible = true
		_soi("paperi", -4.0)
		_kohta = Vector2(PINO_X, PINO_RIVIT[0])
	var avaimet: Array = game._craft_items()
	while _jaettu < avaimet.size() and _vt >= AUKI + 0.10 + _jaettu * JAKO:
		_pino(avaimet[_jaettu])
		_soi("napsu", -8.0, randf_range(0.85, 1.2))
		_jaettu += 1
	if _jaettu >= avaimet.size() and _vt >= AUKI + 0.45 + _jaettu * JAKO:
		_uusi("peli")
		_valitse_lahin()
		_sano("Reppu on tyhjä: ei jatkettavaa eikä jatketta." if avaimet.is_empty() else "Lado tavarat teippiruudukkoon. Muoto ratkaisee, vihkossa on mallit.", 5.0)


func _kasaan(delta: float) -> void:
	var u := clampf(_vt / 0.28, 0.0, 1.0)
	for n: Node3D in _irtaimet():
		n.position.z += 0.05 * u
		n.visible = u < 1.0
	_huivi.visible = u < 1.0
	if u >= 1.0:
		Poyta.avaa(_p, _aste(), jalat)
		if _vt - delta <= TAITTO and _vt > TAITTO:
			_soi("salpa", -2.0, 0.9)
	if _vt >= KASAAN:
		_soi("kolahdus", -2.0, 1.0)
		_quit()


## Kaikki pöydällä irrallaan olevat solmut.
func _irtaimet() -> Array:
	var l: Array = [_vihko.solmu]
	for k: String in _pinot:
		l.append(_pinot[k].solmu)
		l.append(_pinot[k].lappu.solmu)
	for n: Node3D in _solmut:
		if n != null:
			l.append(n)
	for n: Node3D in [_kasi, _nippu]:
		if n != null:
			l.append(n)
	return l


# --- Pinot ------------------------------------------------------------------------------------------------------------------------

static func pinon_paikka(i: int) -> Vector3:
	return Vector3(PINO_X + (i % 3) * PINO_VALI, 0.0004, PINO_RIVIT[mini(i / 3, 4)])


## Tavaran pino pöydälle (tai päivitys): paikka säilyy koko pelin ajan, vaikka pino välillä loppuisi.
func _pino(avain: String) -> Dictionary:
	if not _pinot.has(avain):
		var i := _paikat.size()
		_paikat.append(avain)
		var n := Node3D.new()
		n.name = "Pino " + avain.replace("~", "_")
		n.position = pinon_paikka(i)
		add_child(n)
		_pinot[avain] = {"solmu": n, "paikka": n.position, "n": 0, "lappu": Esineet.lappu(self, n.position + Vector3(0, -0.0004, 0.0345), i)}
	var q: Dictionary = _pinot[avain]
	var n := clampi(_avail(avain), 0, NAKYVIA)
	var s: Node3D = q.solmu
	while s.get_child_count() > n:
		var x := s.get_child(s.get_child_count() - 1)
		s.remove_child(x)
		x.queue_free()
	while s.get_child_count() < n:
		s.add_child(_kappale(avain, s.get_child_count()))
	q.n = n
	q.lappu.teksti.text = "×%d" % maxi(_avail(avain), 0)
	q.lappu.solmu.visible = game._craft_stock(avain) > 0
	return q


## Yksi tavara pinon kerroksessa k, hieman vinossa.
func _kappale(avain: String, k: int) -> Node3D:
	var t := Tavarat.tavara(avain)
	t.position = Vector3([0.0, 0.0012, -0.0010, 0.0006][k % 4], k * Tavarat.kerros(avain), 0.0)
	t.rotation.y = [0.0, 0.035, -0.03, 0.02][k % 4]
	return t


func _pinon_korkeus(avain: String) -> float:
	return int(_pinot[avain].n) * Tavarat.kerros(avain) if _pinot.has(avain) else 0.0


func _paivita_vihko() -> void:
	_vihko.sivu.opitut = game.craft_known
	_vihko.sivu.queue_redraw()
	(_vihko.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Osoitin ----------------------------------------------------------------------------------------------------------------------

func kohteet() -> Array:
	var l: Array = []
	for i in 9:
		l.append({"laji": "ruutu", "i": i, "p": Esineet.ruutu(i), "k": Vector2(Esineet.RUUTU, Esineet.RUUTU) * 0.46})
	for avain: String in _pinot:
		if _avail(avain) > 0 or _held == avain:
			l.append({"laji": "pino", "i": avain, "p": (_pinot[avain].paikka as Vector3) + Vector3(0, 0, 0.004), "k": Vector2(0.038, 0.034)})
	l.append({"laji": "huivi", "i": 0, "p": Vector3(Esineet.RUUDUKKO.x, 0, (Esineet.LEPO_TAKA + Esineet.LEPO_ETU) / 2.0), "k": Vector2(0.112, 0.054)})
	l.append({"laji": "vihko", "i": 0, "p": Esineet.VIHKO, "k": Esineet.VIHKO_K / 2.0})
	return l


func _valitse_lahin() -> void:
	var paras := INF
	for k: Dictionary in kohteet():
		var p: Vector3 = k.p
		var d := (Vector2(p.x, p.z) - _kohta).abs() - (k.k as Vector2)
		var e := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
		if e < paras:
			paras = e
			_kohde = k


## Osoitin kohteeseen (laji, i): testille ja pelin omiin siirtoihin.
func valitse(laji: String, i: Variant = 0) -> bool:
	for k: Dictionary in kohteet():
		if k.laji == laji and k.i == i:
			_kohde = k
			_kohta = Vector2((k.p as Vector3).x, (k.p as Vector3).z)
			return true
	return false


## Lähin kohde suunnassa d (x, z): sivupoikkeama maksaa enemmän kuin matka.
func askella(d: Vector2) -> void:
	var nyt := Vector2((_kohde.p as Vector3).x, (_kohde.p as Vector3).z)
	var paras := INF
	var uusi := {}
	for k: Dictionary in kohteet():
		var e := Vector2((k.p as Vector3).x, (k.p as Vector3).z) - nyt
		var pit := e.dot(d)
		if pit < 0.02:
			continue
		var sivu := maxf(0.0, absf(e.dot(d.orthogonal())) - absf((k.k as Vector2).dot(d.orthogonal().abs())) * 0.6)
		if sivu > pit * 1.6 + 0.02:
			continue
		var hinta := pit + 2.4 * sivu
		if hinta < paras:
			paras = hinta
			uusi = k
	if not uusi.is_empty():
		_kohde = uusi
		_kohta = Vector2((uusi.p as Vector3).x, (uusi.p as Vector3).z)
		_soi("napsu", -22.0, 1.3)


func _mouse_moved(rel: Vector2) -> void:
	if _vaihe != "peli" or str(_teko.get("laji", "")) == "taika":
		super(rel)
		return
	var ennen := _kohde
	_kohta = (_kohta + rel * 0.55).clamp(Vector2(-0.41, -0.28), Vector2(0.41, 0.28))
	_valitse_lahin()
	if ennen.get("laji") != _kohde.laji or ennen.get("i") != _kohde.i:
		_soi("napsu", -24.0, 1.3)


## Näppäintoisto: ensimmäinen askel heti, sitten viive ja tasainen toisto.
func _askel(toiminto: String, delta: float) -> bool:
	if bot or not Input.is_action_pressed(toiminto):
		_toisto.erase(toiminto)
		return false
	if not _toisto.has(toiminto):
		_toisto[toiminto] = 0.30
		return true
	_toisto[toiminto] -= delta
	if _toisto[toiminto] <= 0.0:
		_toisto[toiminto] = 0.14
		return true
	return false


func _siirra(delta: float) -> void:
	if str(_teko.get("laji", "")) == "taika":
		return
	var x := int(_askel("right", delta)) - int(_askel("left", delta))
	var z := int(_askel("back", delta)) - int(_askel("forward", delta))
	if x != 0:
		askella(Vector2(x, 0))
	elif z != 0:
		askella(Vector2(0, z))


# --- Käden työt -------------------------------------------------------------------------------------------------------------------

const NOSTO := 0.17
const IRTI := 0.10

func _tee(delta: float) -> void:
	if _teko.is_empty():
		if _jono.is_empty():
			return
		(_jono.pop_front() as Callable).call()
		if _teko.is_empty():
			return
	_teko.t += delta
	match str(_teko.laji):
		"ota":
			if _teko.t >= _teko.kesto and _kasi == null:
				_tartu()
			if _teko.t >= _teko.kesto + NOSTO:
				_teko = {}
		"laita":
			if _teko.t >= _teko.kesto and _kasi != null:
				_irrota()
			if _teko.t >= _teko.kesto + IRTI:
				_teko = {}
		"taika":
			_taian_kulku(delta)


## Käden matka kohtaan p kestää sitä pidempään, mitä kauempana se on: vartalo ehtii mukaan (s).
func _matka(p: Vector3) -> float:
	var nyt: Vector3 = (_kn.h as Transform3D).origin if (_kn as Dictionary).has("h") else p
	return clampf(0.15 + 0.85 * nyt.distance_to(p), 0.22, 0.48)


## Tavaran paikka pinon päällä (keskikohta), kun kädessä oleva ei ole laskettu mukaan.
func _pinon_paalla(avain: String, kpl := 0) -> Vector3:
	return (_pinot[avain].paikka as Vector3) + Vector3(0, kpl * Tavarat.kerros(avain), 0)


func _ota_pinosta(avain: String) -> void:
	if _held != "" or _avail(avain) <= 0:
		return
	var k: int = mini(_avail(avain), NAKYVIA) - 1
	_teko = {"laji": "ota", "t": 0.0, "avain": avain, "p": _pinon_paalla(avain, k), "ruutu": -1, "kesto": _matka(_pinon_paalla(avain, k))}


func _ota_ruudusta(i: int) -> void:
	if _held != "" or _cells[i] == "":
		return
	_teko = {"laji": "ota", "t": 0.0, "avain": _cells[i], "p": Esineet.ruutu(i) + Vector3(0, 0.0008, 0), "ruutu": i, "kesto": _matka(Esineet.ruutu(i))}


func _tartu() -> void:
	_held = _teko.avain
	if int(_teko.ruutu) >= 0:
		_cells[_teko.ruutu] = ""
		_kasi = _solmut[_teko.ruutu]
		_solmut[_teko.ruutu] = null
		_katso_muoto()
	else:
		_pino(_held)
		_kasi = Tavarat.tavara(_held)
		add_child(_kasi)
	_kasi_k = Tavarat.koko(_held)
	_soi("napsu", -10.0, 1.1)


func _laita_ruutuun(i: int) -> void:
	if _held == "":
		return
	if _cells[i] != "":
		Sfx.palaute("virhe", -10.0)
		_sano("Ruudussa on jo %s. Vapaaseen ruutuun, tai %s takaisin pinoon." % [_item_name(_cells[i]), _nappi("bell")])
		return
	_teko = {"laji": "laita", "t": 0.0, "avain": _held, "p": Esineet.ruutu(i) + Vector3(0, 0.0008, 0), "ruutu": i, "kesto": _matka(Esineet.ruutu(i))}


func _palauta() -> void:
	if _held == "":
		return
	var p := _pinon_paalla(_held, mini(_avail(_held), NAKYVIA - 1))
	_teko = {"laji": "laita", "t": 0.0, "avain": _held, "p": p, "ruutu": -1, "kesto": _matka(p)}


func _irrota() -> void:
	var avain := _held
	_held = ""
	if int(_teko.ruutu) >= 0:
		_cells[_teko.ruutu] = avain
		_solmut[_teko.ruutu] = _kasi
		_kasi.transform = Transform3D(Basis(Vector3.UP, [0.03, -0.04, 0.02][int(_teko.ruutu) % 3]), _teko.p)
		_soi("napsu", -3.0, 0.8)
		_katso_muoto()
	else:
		_kasi.queue_free()
		_pino(avain)
		_soi("napsu", -8.0, 0.95)
	_kasi = null


## Muodon tarkistus aina, kun ruudukko muuttuu.
func _katso_muoto() -> void:
	var osuma := not _match().is_empty()
	if osuma and not _viime_osuma:
		Sfx.palaute("onnistuminen", -12.0)
		_pop("Täsmää!", Esineet.RUUDUKKO + Vector3(0, 0.05, -0.10), Color(1.0, 0.86, 0.35))
	elif not osuma and _cells.count("") <= 7:
		_huuda("vaara", 0.35)
	_viime_osuma = osuma


# --- Taika ------------------------------------------------------------------------------------------------------------------------

## Hetket (s): käsi huivilla, huivi levitetty, sormi huivin päällä, naps, naps, käsi huivilla, huivi pois, nippu kädessä, nippu pinossa.
const TAIKA := [0.34, 0.86, 1.12, 1.30, 1.52, 1.80, 2.22, 2.50, 2.98]
const NIPPU := Vector3(-0.055, 0.0008, 0.078)
const PEITOSSA := 0.229  # huivin etureuna levitettynä


func _taika() -> void:
	var m := _match()
	if m.is_empty():
		Sfx.palaute("virhe", -8.0)
		_sano("Ruudukko on tyhjä." if _cells.count("") == 9 else "Tällä muodolla ei synny mitään. Vilkaise vihkosta.")
		_huuda("vaara", 0.6, true)
		return
	var rc: Dictionary = Reseptit.RECIPES[m.id]
	_teko = {"laji": "taika", "t": 0.0, "m": m, "ulos": "%s~%d" % [Reseptit.base(m.drug), Reseptit.tier(m.drug) + int(rc.cuts)], "kpl": int(rc.yield), "teksti": ""}
	_teko.ennen = _kohoumat()
	_huuda("taika", 0.8, true)


## Ruudukossa olevat tavarat huivin alla: [[keskikohta, puolikoko, korkeus], ...]
func _kohoumat() -> Array:
	var l: Array = []
	for i in 9:
		if _cells[i] != "":
			var k := Tavarat.koko(_cells[i])
			var p := Esineet.ruutu(i)
			l.append([Vector2(p.x, p.z), Vector2(k.x, k.z) / 2.0, k.y])
	return l


func _taian_kulku(delta: float) -> void:
	var t: float = _teko.t
	var ohi := func(h: float) -> bool: return t >= h and t - delta < h
	if ohi.call(TAIKA[0]):
		_soi("kangas", -2.0, 1.0)
	for h: float in [TAIKA[3], TAIKA[4]]:
		if ohi.call(h):
			_soi("naps", 0.0, 1.0 if h == TAIKA[3] else 1.25)
			_kipinoi(NIPPU + Vector3(0, 0.03, 0), 10 if h == TAIKA[3] else 22)
	if ohi.call(TAIKA[4]):
		_valmista()
	if ohi.call(TAIKA[5]):
		_soi("kangas", -1.0, 1.25)
	if ohi.call(TAIKA[6] - 0.12):
		_huuda("valmis", 0.8, true)
		_sano(_teko.teksti, 5.0)
		_paivita_vihko()
	if ohi.call(TAIKA[7]):
		_kasi = _nippu
		_nippu = null
		_kasi_k = Tavarat.koko(_teko.ulos) * Vector3(1, 0, 1) + Vector3(0, int(_teko.kpl) * Tavarat.kerros(_teko.ulos), 0)
		_soi("napsu", -8.0, 0.9)
	if ohi.call(TAIKA[8]):
		_kasi.queue_free()
		_kasi = null
		for avain: String in _pinot.keys() + game._craft_items():
			_pino(avain)
		_soi("napsu", -2.0, 0.75)
		_teko = {}
		_valitse_lahin()


## Ainekset vaihtuvat valmiiseen nippuun huivin alla. Säännöt ja varasto main.gd:ssä (_craft_do).
func _valmista() -> void:
	_teko.teksti = game._craft_do(_teko.m.id, _teko.m.drug)
	_cells = ["", "", "", "", "", "", "", "", ""]
	_viime_osuma = false
	for i in 9:
		if _solmut[i] != null:
			(_solmut[i] as Node3D).queue_free()
			_solmut[i] = null
	_nippu = _nippusolmu(_teko.ulos, _teko.kpl)
	_nippu.position = NIPPU
	add_child(_nippu)
	if not _pinot.has(_teko.ulos):
		_pino(_teko.ulos)
		_nayta_pino(_teko.ulos, 0)
	game._craft_learn()


## Pinon näkyvä määrä pakolla (nippu on vielä matkalla pinoon).
func _nayta_pino(avain: String, n: int) -> void:
	var s: Node3D = _pinot[avain].solmu
	while s.get_child_count() > n:
		var x := s.get_child(s.get_child_count() - 1)
		s.remove_child(x)
		x.queue_free()
	_pinot[avain].n = n


## Valmiit pussit pinossa kuminauhan alla.
func _nippusolmu(avain: String, kpl: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Nippu"
	var k := Tavarat.koko(avain)
	var h := Tavarat.kerros(avain)
	for i in kpl:
		var t := Tavarat.tavara(avain)
		t.position.y = i * h
		n.add_child(t)
	var kumi := StandardMaterial3D.new()
	kumi.albedo_color = Color(0.72, 0.42, 0.16)
	kumi.roughness = 0.7
	var x := k.x * 0.36
	var y1 := kpl * h
	for q: Array in [[Vector3(0.0022, 0.0009, k.z + 0.0015), Vector3(x, y1 + 0.0003, 0)], [Vector3(0.0022, y1, 0.0009), Vector3(x, y1 / 2.0, k.z / 2.0 + 0.0005)],
			[Vector3(0.0022, y1, 0.0009), Vector3(x, y1 / 2.0, -k.z / 2.0 - 0.0005)]]:
		var mi := B.mesh(n, B.boxm(q[0]), q[1], Color.WHITE)
		mi.material_override = kumi
	return n


## Huivi piirretään uudelleen vain, kun sen muoto muuttuu.
func _huivin_muoto(taka: float, etu: float, alla: Array, kasi := Vector3.INF) -> void:
	var avain := "%.4f %.4f %s %s" % [taka, etu, alla, kasi]
	if avain == _huivi_nyt:
		return
	_huivi_nyt = avain
	Esineet.aseta(_huivi, taka, etu, alla, kasi)


## Huivin etureunan ote taian hetkellä t (piste kankaan reunassa).
func _huivin_reuna(t: float) -> Vector3:
	var u := smoothstep(TAIKA[0], TAIKA[1], t) if t < TAIKA[3] else 1.0 - smoothstep(TAIKA[5], TAIKA[6], t)
	return Vector3(Esineet.RUUDUKKO.x + 0.045, 0.012 + 0.058 * sin(PI * u), lerpf(Esineet.LEPO_ETU, PEITOSSA, u))


func _nayta_huivi() -> void:
	if str(_teko.get("laji", "")) != "taika" or _teko.t < TAIKA[0] or _teko.t >= TAIKA[6]:
		_huivin_muoto(Esineet.LEPO_TAKA, Esineet.LEPO_ETU, [])
		return
	var t: float = _teko.t
	var r := _huivin_reuna(t)
	var u := (r.z - Esineet.LEPO_ETU) / (PEITOSSA - Esineet.LEPO_ETU)
	var pidossa := t < TAIKA[1] + 0.04 or t > TAIKA[5] - 0.02
	var alla: Array = _teko.ennen
	if t >= TAIKA[3]:  # kohoumat liukuvat yhteen keskelle
		var v := smoothstep(TAIKA[3], TAIKA[4], t)
		var k := Tavarat.koko(_teko.ulos)
		var h := int(_teko.kpl) * Tavarat.kerros(_teko.ulos)
		alla = alla.map(func(e: Array) -> Array:
			return [(e[0] as Vector2).lerp(Vector2(NIPPU.x, NIPPU.z), v), (e[1] as Vector2).lerp(Vector2(k.x, k.z) / 2.0, v), lerpf(e[2], h, v)])
	_huivin_muoto(lerpf(Esineet.LEPO_TAKA, Esineet.HUIVI_TAKA, minf(1.0, u * 1.6)), r.z, alla, r if pidossa else Vector3.INF)


# --- Kädet ja kamera ---------------------------------------------------------------------------------------------------------------

func _rajaukset() -> Dictionary:
	return {
		"kyykky": [Vector3(0.0, 0.26, 0.70), Vector3(0, -0.24, 0.05), 60.0],
		"poyta": [Vector3(0.02, 0.52, 0.36), Vector3(0.01, 0.0, 0.012), 52.0],
		"vihko": [Vector3(-0.225, 0.40, 0.150), Vector3(-0.300, 0.0, -0.145), 42.0],
		"taika": [Vector3(0.0, 0.47, 0.36), Vector3(-0.035, 0.0, 0.050), 48.0],
	}


func _kuvakulma() -> Array:
	var n := "poyta"
	if _vaihe == "auki" and _vt < 1.20:
		n = "kyykky"
	elif _vaihe == "kasaan" and _vt > 0.30:
		n = "kyykky"
	elif str(_teko.get("laji", "")) == "taika":
		var t: float = _teko.t
		n = "taika" if t < TAIKA[7] else "poyta"
		if t < TAIKA[0] + 0.10 or (t > (TAIKA[5] + TAIKA[6]) / 2.0 and t < TAIKA[6] + 0.05):  # huivi on kaukana: pää mukaan
			_rajaus = n
			return poyta_rajaus(Vector3(Esineet.RUUDUKKO.x, 0, Esineet.LEPO_ETU))
	elif _vaihe == "peli" and _kohde.get("laji", "") == "vihko":
		n = "vihko"
	_rajaus = n
	if n != "poyta" or _vaihe != "peli" or _kohde.is_empty():
		return _rajaukset()[n]
	return poyta_rajaus(_teko.p if _teko.has("p") else _kohde.p)  # pää seuraa käden työtä, muuten osoitinta


## Pää nojaa kohteen perässä, jotta käsi yltää taakse ja reunoille.
func poyta_rajaus(p: Vector3) -> Array:
	var r: Array = _rajaukset().poyta
	var n := clampf((0.03 - p.z) * 0.75, 0.0, 0.15)
	return [(r[0] as Vector3) + Vector3(p.x * 0.22, -0.02 * n / 0.15, -n), (r[1] as Vector3) + Vector3(p.x * 0.16, 0, -n * 0.45), r[2]]


## Hartioiden paikka, kun oikea käsi on kohdassa p: vartalo siirtyy sivulle, jolloin ranne ja kyynärpää pysyvät liikelaajuudessaan.
func hartiat(p: Vector3) -> Vector3:
	var a := smoothstep(0.02, 0.14, p.x)
	var x := 0.080 + 0.045 * smoothstep(-0.14, -0.05, p.x) + 0.045 * a + 0.035 * smoothstep(0.14, 0.30, p.x)  # kohde näin paljon hartioiden keskilinjasta oikealle
	x += 0.075 * (1.0 - a) * smoothstep(-0.03, -0.085, p.z) + 0.100 * a * smoothstep(-0.12, -0.20, p.z)
	return HARTIAT + Vector3(p.x - x, 0, 0)


func _huudot() -> Dictionary:
	return HUUDOT


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "esine"


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if not malli in ["osoitus", "lepo"]:
		return super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var o: Array = OTTEET[malli]
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var ky: Vector3 = o[7] if kyynar == Vector3.ZERO else kyynar
	if malli == "osoitus":  # sormenpää kehyksen origossa, sormi -Z
		var s: float = g.scale
		var z := -(g.suunta as Vector3)
		var y := -(g.pehmea as Vector3)
		var paa: Vector3 = (g.karki as Vector3) - (g.suunta as Vector3) * SORMENPAA / s
		return {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.55), "kyynar": ky, "pinsetti": g.rots, "kasi": Transform3D(Basis(y.cross(z).normalized() / s, y / s, z / s), paa).affine_inverse()}
	var y := -(g.n as Vector3)  # kämmen alaspäin, käden luu kehyksen origossa
	var z := -(g.f as Vector3)
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, lepokasi.sormet, lepokasi.peukalo), "kyynar": ky, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(y.cross(z).normalized(), y, z).transposed(), Vector3.ZERO)}


## Tavaran otekehys: origo tavaran keskellä, kuitenkin sormien verran pöydän yllä.
const OTE_Y := 0.0105
var ote_yaw := 0.1122  # käden kulma pystyakselin ympäri


func otekehys(p: Vector3, korkeus: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, ote_yaw), p + Vector3(0, maxf(korkeus / 2.0, OTE_Y), 0))


var leiju := Vector3(0.046, 0.058, 0.062)  # tavaraa pitelevän käden odotuspaikka kohteesta: kohde jää näkyviin
const LEPO := Vector3(0.175, 0.050, 0.225)  # tyhjä käsi odottaa pöydän etureunalla, ettei se peitä pinoja


func _leijukohta() -> Vector3:
	if _kohde.is_empty() or _kohde.laji == "vihko":
		return LEPO
	var p: Vector3 = _kohde.p
	if _held == "":
		return LEPO + (p - LEPO) * Vector3(0.22, 0.0, 0.12)
	return p + Vector3(0, _pinon_korkeus(_kohde.i) if _kohde.laji == "pino" else 0.0, 0) + leiju


func _kaden_kohde() -> Array:
	if _vaihe == "auki" or _vaihe == "kasaan":
		var u := _aste()
		if u < (0.18 if _vaihe == "kasaan" else 0.10):  # lähes kiinni olevaan salkkuun oikea käsi ei enää ylety  # suljettuun salkkuun oikea ei yllä luontevasti: vasen pitää, oikea tarttuu, kun levyt aukeavat
			return []
		if u > 0.62 and _vaihe == "auki":
			return ["leiju", "esine", otekehys(LEPO, 0.02), 0.42]
		return ["reuna", "reuna", reunakehys(1), 0.20 if _vaihe == "auki" else TAITTO - 0.04]
	if str(_teko.get("laji", "")) == "taika":
		var t: float = _teko.t
		if t < TAIKA[1] + 0.05:
			return ["liina", "liina", liinakehys(_huivin_reuna(t)), TAIKA[0] - 0.02]
		if t < TAIKA[4] + 0.06:
			return ["osoitus", "osoitus", _naputus(t), TAIKA[2] - TAIKA[1] - 0.07]
		if t < TAIKA[6]:
			return ["liina2", "liina", liinakehys(_huivin_reuna(t)), TAIKA[5] - TAIKA[4] - 0.08]
		var h: float = int(_teko.kpl) * Tavarat.kerros(_teko.ulos)
		var maali := _pinon_paalla(_teko.ulos, int(_pinot[_teko.ulos].n))
		var u := smoothstep(TAIKA[7], TAIKA[8], t)
		var p := NIPPU.lerp(maali, u) + Vector3(0, 0.075 * sin(PI * u), 0)
		return ["nippu", "esine", otekehys(p, h), TAIKA[7] - TAIKA[6] - 0.01]
	if not _teko.is_empty():
		var h: float = Tavarat.koko(_teko.avain).y
		if _teko.laji == "ota":
			if _teko.t < _teko.kesto:
				return ["ota", "esine", otekehys(_teko.p, h), _teko.kesto - 0.01]
		elif _teko.t < _teko.kesto:
			return ["laita", "esine", otekehys(_teko.p, h), _teko.kesto - 0.01]
	return ["leiju", "esine", otekehys(_hover, Tavarat.koko(_held).y if _held != "" else 0.02), 0.17]


## Huivin etureunan ote: +X kankaan normaali, +Y kankaasta ulos pelaajaan.
static func liinakehys(p: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Vector3(0, 0, 1), Vector3.UP.cross(Vector3(0, 0, 1))), p)


## Etulaidan ote avatessa: +X levyn normaali, +Y levystä pelaajaan päin.
func reunakehys(i: int) -> Transform3D:
	var r := Poyta.reuna(_p, i)
	return Transform3D(Basis(r.basis.y, r.basis.z, r.basis.y.cross(r.basis.z)), r.origin)


var naputus_suunta := Vector3(-0.30, -0.80, -0.52)


## Etusormi napauttaa huivia kahdesti.
func _naputus(t: float) -> Transform3D:
	var lahin := INF
	for h: float in [TAIKA[3], TAIKA[4]]:
		lahin = minf(lahin, absf(t - h))
	var alla: float = int(_teko.kpl) * Tavarat.kerros(_teko.ulos) if t > (TAIKA[3] + TAIKA[4]) / 2.0 else 0.0
	for e: Array in _teko.ennen:
		var d := (Vector2(NIPPU.x, NIPPU.z) - (e[0] as Vector2)).abs() - (e[1] as Vector2)
		if alla == 0.0 and d.x < 0.0 and d.y < 0.0:
			alla = e[2]
	var z := -naputus_suunta.normalized()
	var y := (Vector3.UP - z * Vector3.UP.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), NIPPU + Vector3(0, alla + 0.012 + 0.030 * smoothstep(0.0, 0.10, lahin), 0))


## Vasen käsi avaa pöydän ja lepää sitten sen reunalla.
func _vasemman_kohde() -> Array:
	if _vaihe == "auki" or _vaihe == "kasaan":
		if _vaihe == "kasaan" or _aste() <= 0.62:
			return ["reuna", "reuna_vasen", reunakehys(0), TARTTUU - 0.02 if _vaihe == "auki" else TAITTO - 0.04]
	return ["lepo", "lepo", lepokehys(Vector3(lepokasi.x, 0.0, lepokasi.z), lepokasi.kaanto), 0.45]


func lepokehys(p: Vector3, kaanto: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, lepokasi.nokka) * Basis(Vector3.BACK, lepokasi.kallistus), p + Vector3(0, lepokasi.korkeus, 0))


## Kädet tulevat pöydän etureunan yli, eivät levyn läpi.
func _piilokasi(lr := "_r") -> Transform3D:
	if lr == "_l":
		return lepokehys(Vector3(-0.34, 0.08, 0.42), -0.3) if _vaihe == "peli" or _vt > AUKI * 0.9 else super(lr)
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3(0.34, 0.12, 0.52)) if _vaihe == "peli" or _vt > AUKI * 0.9 else super(lr)


func _liukukaari(lr: String, mista: String, mihin: String, u: float) -> Vector3:
	if mista == "reuna" or mihin == "reuna":  # levyn etureunan ympäri, ei sen läpi
		var e := pow(u, 0.45) if mista == "reuna" else pow(u, 1.0 / 0.45)
		return Vector3(0, 0.095 * sin(PI * (pow(u, 0.6) if mista == "reuna" else u)), 0.10 * sin(PI * e))
	if lr == "_r" and mista in ["ota", "laita", "nippu"] and mihin == "leiju":  # ensin ylös, sitten sivulle
		return Vector3(0, 0.050 * sin(PI * pow(u, 0.45)), 0)
	if lr == "_r" and mihin in ["ota", "laita"]:  # naapurien yli, lopuksi suoraan alas
		return Vector3(0, 0.048 * sin(PI * pow(u, 1.5)), 0)
	if lr == "_r" and mihin in ["nippu", "osoitus", "liina2"]:
		return Vector3(0, 0.022 * sin(PI * pow(u, 0.7)), 0)
	return Vector3.ZERO


func _nayta(delta: float) -> void:
	if _vaihe == "peli":
		var h := _leijukohta()
		_hover = h if _hover == Vector3.INF else _hover.lerp(h, 1.0 - exp(-15.0 * delta))
	elif _hover == Vector3.INF:
		_hover = Vector3(0.20, 0.08, 0.16)
	var maali := HARTIAT
	if _vaihe == "peli":
		var k := _kaden_kohde()
		var p := (k[2] as Transform3D).origin
		if (_kn as Dictionary).has("h"):  # hartiat kulkevat käden mukana ja ovat perillä ennen sitä
			var nyt: Vector3 = ((_kn.h as Transform3D) * (_ote(k[1]).kasi as Transform3D).affine_inverse()).origin
			p = nyt.lerp(p, smoothstep(0.0, 0.7, float(_liuku["_r"].t) / maxf(k[3], 0.01)) if k[0] == _liuku["_r"].avain else 0.0)
		maali = hartiat(p)
		maali.x += (_kuvakulma()[0] as Vector3).x - eye.x  # pää on vielä matkalla: hartiat jo perillä
	_omat.siirto = (_omat.siirto as Vector3).lerp(maali, 1.0 - exp(-24.0 * delta))
	if _vaihe != "kasaan":
		_nayta_huivi()


## Kädessä oleva tavara todelliseen käteen: sama kehys kuin otteessa.
func _kadet_valmis() -> void:
	if _kasi == null or (_kn as Dictionary).is_empty() or not _kasi.is_inside_tree() or _vaihe == "kasaan":
		return
	var f: Transform3D = _omat.kadessa("_r") * (_ote("esine").kasi as Transform3D).affine_inverse()
	var alas := maxf(_kasi_k.y / 2.0, OTE_Y)
	_kasi.transform = f * Transform3D(Basis(Vector3.UP, -ote_yaw), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -alas, 0))


# --- Käyttöliittymä ja äänet ---------------------------------------------------------------------------------------------------------

func _tilanne() -> String:
	if _vaihe != "peli" or str(_teko.get("laji", "")) == "taika":
		return ""
	var m := _match()
	if not m.is_empty():
		var rc: Dictionary = Reseptit.RECIPES[m.id]
		return "%s · %d annosta, teho %d %%" % [rc.name, int(rc.yield), roundi(100.0 * pow(0.5, Reseptit.tier(m.drug) + int(rc.cuts)))]
	return "Kädessä: %s" % _item_name(_held) if _held != "" else ""


func _ohjeteksti() -> String:
	var pois := "%s taita pöytä" % Lopetus.cap()
	if _vaihe != "peli" or _kohde.is_empty():
		return pois if _vaihe == "auki" else ""
	if str(_teko.get("laji", "")) == "taika":
		return pois
	var e := ""
	match str(_kohde.laji):
		"pino":
			e = "takaisin pinoon" if _held != "" else "ota käteen"
		"ruutu":
			e = ("laske ruutuun" if _cells[_kohde.i] == "" else "") if _held != "" else ("ota käteen" if _cells[_kohde.i] != "" else "")
		"huivi":
			e = "huivi ruudukon yli"
	var q := ""
	if _held != "":
		q = "%s takaisin pinoon" % Settings.cap("bell")
	elif _cells.count("") < 9:
		q = "%s tyhjennä ruudukko" % Settings.cap("bell")
	var osat := ["[Hiiri] tai %s %s siirrä" % [Settings.pair("left", "right"), Settings.pair("forward", "back")], "%s %s" % [Settings.cap("interact"), e] if e != "" else "", q, pois]
	return "   ".join(osat.filter(func(t: String) -> bool: return t != ""))


func _hud_esteet(s: Vector2) -> Array:
	if _rajaus == "kyykky":
		return [Rect2(s.x * 0.25, 120, s.x * 0.5, s.y - 230)]
	var l: Array = []
	for a: Array in [[Vector3(-0.20, 0, -0.21), Vector3(0.40, 0, 0.23)], [Vector3(-0.20, 0, -0.21), Vector3(0.40, 0, 0.23)], [Vector3(-0.41, 0, -0.26), Vector3(-0.21, 0, 0.03)]]:
		var r := Rect2(_ruudulla(a[0]), Vector2.ZERO)  # ruudukko, huivi ja pinot kahdesti: niiden päälle vain pakosta
		for q: Vector3 in [Vector3(a[1].x, 0, a[0].z), Vector3(a[0].x, 0, a[1].z), a[1]]:
			r = r.expand(_ruudulla(q))
		l.append(r)
	return l


## Osoitin: kulmat kohteen ympärillä ja nimilappu.
func _piirra_peli(ci: Control, _s: Vector2, f: Font, vaalea: Color, esteet: Array) -> void:
	if _vaihe != "peli" or _kohde.is_empty() or str(_teko.get("laji", "")) == "taika":
		return
	var p: Vector3 = _kohde.p
	var k: Vector2 = _kohde.k
	var y := 0.002
	var kul: Array[Vector2] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kul.append(_ruudulla(Vector3(p.x + c.x * k.x, y, p.z + c.y * k.y)))
	var osuma: bool = _kohde.laji == "huivi" and not _match().is_empty()
	var vari := Color(1.0, 0.82, 0.25) if osuma or _kohde.laji != "huivi" else Color(0.85, 0.85, 0.85)
	var syke := 0.75 + 0.25 * sin(_t * 5.0)
	for i in 4:
		for j: int in [(i + 1) % 4, (i + 3) % 4]:
			var v := (kul[j] - kul[i]) * 0.26
			ci.draw_line(kul[i], kul[i] + v, Color(0.10, 0.05, 0.0, 0.75), 8.0, true)
			ci.draw_line(kul[i], kul[i] + v, Color(vari, syke), 4.0, true)
	var t := ""
	match str(_kohde.laji):
		"pino":
			t = "%s ×%d" % [_item_name(_kohde.i), maxi(_avail(_kohde.i), 0)]
		"ruutu":
			t = _item_name(_cells[_kohde.i]) if _cells[_kohde.i] != "" else ""
		"huivi":
			t = "Taikahuivi: valmis" if osuma else "Taikahuivi"
		"vihko":
			t = "Reseptivihko %d/%d" % [game.craft_known.size(), Reseptit.IDS.size()]
	if t == "":
		return
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24.0
	var ylin := minf(kul[0].y, kul[1].y) - (22.0 if _kohde.laji != "pino" else 46.0)
	var r := Rect2(clampf((kul[0].x + kul[1].x) / 2.0 - w / 2.0, 8.0, _s.x - w - 8.0), maxf(ylin - 14.0, 100.0), w, 28)
	MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 8)
	ci.draw_string(f, r.position + Vector2(0, 20), t, HORIZONTAL_ALIGNMENT_CENTER, w, 18, vaalea)
	esteet.append(r)


func _aanitaulu() -> Dictionary:
	return {
		"napsu": [[[1500.0, 0.10, 140.0], [820.0, 0.16, 90.0], [360.0, 0.16, 60.0]], 0.24, 120.0, 0.08],
		"paperi": [[[180.0, 0.05, 12.0]], 0.42, 6.5, 0.55],
		"salpa": [[[2700.0, 0.22, 38.0], [4100.0, 0.16, 50.0], [1250.0, 0.16, 46.0]], 0.24, 90.0, 0.16],
		"kolahdus": [[[118.0, 0.50, 17.0], [236.0, 0.26, 24.0], [610.0, 0.10, 45.0], [2300.0, 0.05, 40.0]], 0.30, 70.0, 0.34],
		"kangas": [[[90.0, 0.03, 10.0]], 0.34, 5.0, 0.60],
		"naps": [[[196.0, 0.30, 26.0], [392.0, 0.14, 34.0], [1650.0, 0.07, 80.0]], 0.22, 110.0, 0.18],
	}
