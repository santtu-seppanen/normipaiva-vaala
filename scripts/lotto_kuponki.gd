extends "res://scripts/kasipeli.gd"
## Lottokupongin täyttö K-Marketin Veikkaus-pisteellä (#111 idea 9, main.gd _on_lotto_requested): pelaaja seisoo kirjoitustason ääressä omin
## käsin. Peli on kuponkipisteen (myymala.gd) lapsi: origo tason pinnan keskellä, +X oikealle, +Z pelaajaan; taso on kallellaan (TASO).
##   "ota"    – oikea käsi ottaa kupongin lokerosta, laskee sen tasolle ja ottaa ketjukynän pidikkeestä.
##   "taytto" – kynä liikkuu hiirellä tai liikenäppäimillä numerosta toiseen ruudukossa A. E vetää pystyviivan (7 numeroa 39:stä) ja Q arpoo
##              loput. Merkkiä ei voi kumittaa: E merkityn numeron kohdalla rypistää kupongin, ja muut numerot tulevat uuteen.
##   "ryppy", "vie" (kynä pidikkeeseen ja kuponki käteen), sitten peli loppuu.
## Vuoden 1993 kupongista: pystyviiva, uusi kuponki virheestä, 2,50 mk ruudukolta ja pelin päättyminen lauantaina klo 20.
## tulos(): 7 numeroa nousevassa järjestyksessä tai [] (jäi kesken).

const Paperi := preload("res://scripts/lotto_paperi.gd")
const Esineet := preload("res://scripts/lotto_esineet.gd")

const PICK := 7
const HUUDOT := {
	"alku": [["isäntä", "Kupongit on lokerossa ja kynä ketjussa."], ["", "Lottoomaan? Jätä minullekin jotain."], ["", "Minä oon jo lottonnu. Turha yrittää."]],
	"ohje": [["isäntä", "Seitsemän numeroa. Pelkkä pystyviiva riittää."], ["", "Viiva pystyyn. Kone ei ymmärrä rukseja."]],
	"puoli": [["", "Pane vaimon syntymäpäivä. Muistatpahan senkin."], ["", "Samat numerot vuodesta seitsemänkymmentäyksi. Kerran kaksi oikein."], ["", "Minä otan aina rekkarista."],
		["isäntä", "Viime viikon rivi on siinä seinällä."], ["", "Naapuri voitti kerran. Ei oo sen jälkeen tervehtinyt."]],
	"pari": [["", "Kaks peräkkäin? Ei semmosta ikinä tule."], ["", "Peräkkäiset on heittämistä hukkaan."]],
	"kolmetoista": [["", "Kolmetoista! Uskaliasta."], ["", "Kolmetoista ei tuu. Eikä jos tulee."]],
	"kahdeksas": [["", "Seitsemän. Ei kahdeksan."], ["isäntä", "Seitsemän riittää, kone ei ota enempää."]],
	"uusi": [["", "Kupongit on ilmaisia, metsä ei."], ["isäntä", "Virheestä uusi kuponki, niin siinä lukee."], ["", "Joko taas? Mieti ennen kun vetelet."]],
	"arpo": [["", "Silmät kiinni on yhtä hyvä systeemi."], ["", "Noin minäkin puolisoni valitsin."]],
	"valmis": [["", "Siinä on miljoonarivi. Vaimo pakkaa jo."], ["isäntä", "Tuo tänne kassalle. Kaks viiskymmentä."], ["", "Jos voitat, minä kannoin sulle halkoja."]],
}
const TASO := Basis(Vector3(1, 0, 0), Vector3(0, 0.96126170, 0.27563736), Vector3(0, -0.27563736, 0.96126170))  # 16 astetta lukijaan
const TASOLLA := Vector3(0, 0.98442, 0.26413)  # tason pinnan keskikohta pisteen kehyksessä
const KUPONKI := Vector3(0.078, 0.0014, 0.004)  # täytettävä kuponki tason kehyksessä
const LOTTO_X := 0.07  # lokeron nippu, josta kuponki otetaan
const SILMA := Vector3(0.0, 0.47, 0.30)
const HARTIAT := Vector3(0.01, 0.13, 0.03)
## Otteet: kyynärpään suunnat on haettu niin, ettei nivelraja joudu kääntämään kyynärpäätä missään pelin asennossa (lotto_kuvat.gd vakaa).
var OTTEET := {
	"kyna": [0.0052, Vector3(0, 0.036, 0), [0.7, 0.75, 0.25], LOYSA, 2.5, false, 0.0, Vector3(0.72, -0.34, 0.6)],
	"lepo": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, 0.5, 0.1)],
	"laita": [0.0012, Vector3(0, -0.010, 0), [0.45, 0.50, 0.20], LOYSA, 2.0, true, 0.8, Vector3(0.72, -0.40, 0.55)],
	"pallo": [0.0170, Vector3.ZERO, [0.75, 0.80, 0.35], LOYSA, 10.0, true, 0.0, Vector3(0.13, -0.64, 0.75)],
}
const SIVU := 0.9  # kynä etusormen kyljellä (eu_lomake_game.gd)
var kyna_akseli := Vector3(0.35, 1.0, 0.4)
var kyna_seuraa := 1.6
var kyna_kierto := 17.0 * TAU / 24.0
var lepokasi := {"korkeus": 0.0354, "nokka": 0.30, "kallistus": 0.0145, "sormet": 0.97, "peukalo": 0.0, "x": -0.105, "z": 0.170, "kaanto": -0.41}

var bot := false  # testi: kiinteä askel ja syöte ohjelmasta

var _vaihe := "ota"
var _vt := 0.0
var _sel: Array[int] = []
var _jono: Array[int] = []  # numerot, joiden viiva on vielä vetämättä
var _nro := 20  # numero kynän alla
var _kohta := Vector2.ZERO  # kynän kohta kupongilla (px)
var _antaa := false  # rivi valmis: E vie kupongin
var _tyo := {}
var _toisto := {}
var _paperi: Control
var _arkki: MeshInstance3D
var _alla: MeshInstance3D
var _otettu: MeshInstance3D  # lokeron etummainen kuponki
var _kyna: Node3D
var _ketju: MultiMeshInstance3D
var _kehys := Transform3D()
var _kyna_p := Vector3.INF
var _katselu := 0.0  # aika ilman syötettä: käsi siirtyy syrjään, jotta koko ruudukko näkyy
var _syrjassa := 0.0
var _viime_kohta := Vector2.ZERO
var _pallot: Array = []  # [solmu, alku, loppu, aika]
var _tyhja: Control
var _siemen := 1
var _puoli_t := 7.0
var _valmis := false
var _uusia := 0


func _init() -> void:
	super()
	_rajaus = "piste"
	kumarrus = 0.10
	huojunta = 0.10  # lähikuva suurentaa pään liikkeen


func _start() -> void:
	super()
	_omat.siirto = HARTIAT
	_omat.kaanto = 0.0
	_cam.near = 0.05
	var tavarat := get_parent().get_node_or_null("Tasotavarat") as Node3D
	if tavarat != null:
		tavarat.visible = false
	var taso := Node3D.new()
	taso.name = "Taso"
	taso.transform = Transform3D(TASO, Vector3.ZERO)
	add_child(taso)
	_paperi = Paperi.luo(self)
	_tyhja = Paperi.luo(self, "lotto", 0.5)
	_arkki = Esineet.arkki(self, _paperi.vp.get_texture())
	for i in 2:  # varakupongit täytettävän alla
		var a := Esineet.arkki(taso, _tyhja.vp.get_texture(), false)
		a.transform = Transform3D(Basis(Vector3.UP, [0.006, -0.008][i]), KUPONKI - Vector3([0.0006, -0.0008][i], 0.0004 * (i + 1), [-0.0009, 0.0012][i]))
		a.visible = false
		if i == 0:
			_alla = a
		else:
			_alla.set_meta("toinen", a)
	# Lokeroiden etummaiset kupongit oikealla painatuksella
	var vakio := Paperi.luo(self, "vakio", 0.5)
	var viking := Paperi.luo(self, "viking", 0.5)
	for i in 3:
		var kuva: Texture2D = [vakio, _tyhja, viking][i].vp.get_texture()
		for sx: float in [-1.0, 1.0]:
			for k in ([3, 4] if i == 1 and sx > 0.0 else [4]):
				var a := Esineet.arkki(self, kuva, false)
				a.transform = _pisteesta(Esineet.lokerossa(-0.36 + i * 0.36 + sx * 0.07, k)) * Transform3D(Basis(), Vector3(0, 0.0012, 0))
				if i == 1 and sx > 0.0 and k == 4:
					_otettu = a
	Esineet.pidike(taso)
	_kyna = Esineet.kyna(self)
	_ketju = Esineet.ketju(taso)
	_lisavalo(Vector3(-0.25, 0.75, 0.35), 0.5)
	_valitse(20)
	_asettele(0.0)
	_huuda("alku", 0.9, true)


func _exit_tree() -> void:
	var p := get_parent()
	if p != null and p.has_node("Tasotavarat"):
		(p.get_node("Tasotavarat") as Node3D).visible = true
	super()


static func _pisteesta(t: Transform3D) -> Transform3D:
	return Transform3D(Basis(), -TASOLLA) * t


static func tasolla(p: Vector3) -> Vector3:
	return TASO * p


func tulos() -> Array:
	return selected() if _valmis else []


func selected() -> Array:
	var r: Array = _sel.duplicate()
	r.sort()
	return r


func phase() -> String:
	return _vaihe


## Testille: kynällä on vielä töitä tai kuponki on liikkeessä.
func kiireinen() -> bool:
	return _vaihe in ["ota", "ryppy", "vie"] or not _tyo.is_empty() or not _jono.is_empty()


# --- Kulku ----------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0


func _process(delta: float) -> void:
	if not _done and not bot and Input.is_action_just_pressed("jump"):
		confirm()
	super(1.0 / 60.0 if bot else delta)


func _action() -> void:
	if _vaihe == "vie":
		_vt = maxf(_vt, VIENTI[2])
	elif _vaihe == "taytto" and _vt > 0.2:
		if _antaa:
			confirm()
		else:
			toggle(_nro)


func _alt_action() -> void:
	if _vaihe == "taytto":
		quick_pick()


## Viiva numeroon n (1..39), tai merkitty numero pois: silloin otetaan uusi kuponki, johon muut numerot merkitään. Kahdeksatta ei oteta.
func toggle(n: int) -> void:
	if _vaihe == "vie" or n < 1 or n > Paperi.N:
		return
	if n in _sel:
		_sel.erase(n)
		_antaa = false
		if n in _jono:
			_jono.erase(n)
		else:
			_rypista()
		return
	if _sel.size() >= PICK:
		_shake = 0.5
		Sfx.palaute("virhe", -8.0)
		_huuda("kahdeksas", 1.0, true)
		_sano("Seitsemän on täynnä. Väärä numero? Merkityn kohdalla %s: uusi kuponki." % _nappi("interact"))
		return
	_merkitse(n)
	if n == 13:
		_huuda("kolmetoista", 0.8, true)
	elif (n - 1) in _sel or (n + 1) in _sel:
		_huuda("pari", 0.6, true)
	_puoli_t = maxf(_puoli_t, 3.0)


func _merkitse(n: int) -> void:
	_sel.append(n)
	_jono.append(n)


func quick_pick() -> void:
	if _vaihe == "vie" or _sel.size() >= PICK:
		return
	var pool: Array[int] = []
	for n in range(1, Paperi.N + 1):
		if not n in _sel:
			pool.append(n)
	pool.shuffle()
	while _sel.size() < PICK:
		_merkitse(pool.pop_back())
	_huuda("arpo", 0.8, true)


func confirm() -> void:
	if _vaihe != "taytto":
		return
	if _sel.size() < PICK:
		Sfx.palaute("virhe", -8.0)
		_sano("Riviin puuttuu vielä %d %s." % [PICK - _sel.size(), "numero" if PICK - _sel.size() == 1 else "numeroa"])
		return
	if not _jono.is_empty() or not _tyo.is_empty():
		return
	_uusi("vie")
	_paperi.korosta(0)


func _peli(delta: float) -> void:
	_vt += delta
	match _vaihe:
		"ota":
			_ota(delta)
		"taytto":
			_tayta(delta)
		"ryppy":
			_ryppy(delta)
		"vie":
			_vie(delta)
	for q: Array in _pallot:
		q[3] = minf(1.0, float(q[3]) + delta / 0.30)
		var u: float = q[3]
		var a: Vector3 = q[1]
		var b: Vector3 = q[2]
		(q[0] as Node3D).position = Vector3(lerpf(a.x, b.x, u), lerpf(a.y, b.y, u * u), lerpf(a.z, b.z, u))
		(q[0] as Node3D).rotation = Vector3(0.6, 0, 1.9) * (1.0 - pow(1.0 - u, 2.0))


func _hetki(t: float, delta: float) -> bool:
	return _vt >= t and _vt - delta < t


const OTTO := [0.55, 1.45, 1.62, 2.02]  # käsi lokerolla, kuponki tasolla, ote irti, kynä kädessä


func _ota(delta: float) -> void:
	if _hetki(OTTO[0], delta):
		_soi("paperi", -3.0, 1.15)
	if _hetki(OTTO[1], delta):
		_soi("paperi", -9.0, 0.9)
	if _hetki(OTTO[3], delta):
		_soi("ketju", -4.0)
		_huuda("ohje", 1.0)
		_uusi("taytto")


func _tayta(delta: float) -> void:
	_siirra(delta)
	_kirjoita(delta)
	if _sel.size() >= 2 and _sel.size() < PICK:
		_puoli_t -= delta
		if _puoli_t <= 0.0:
			_puoli_t = randf_range(10.0, 15.0)
			_huuda("puoli", 0.9)


# --- Kynä -------------------------------------------------------------------------------------------------------------------

const VETO := 0.15  # viivan veto (s)


func _valitse(n: int) -> void:
	_nro = n
	_antaa = false
	_kohta = Paperi.ruutu(n).get_center() + Vector2(6, 10)


func _mouse_moved(rel: Vector2) -> void:
	if _vaihe == "taytto":
		_ohjaa(rel * 0.075 * Paperi.PXM / 1000.0)
	else:
		super(rel)


func _ohjaa(d: Vector2) -> void:
	var a := Paperi.ruutu(1).position
	var b := Paperi.ruutu(36).end
	b.y = Paperi.ruutu(39).end.y
	_kohta = (_kohta + d).clamp(a - Vector2(20, 20), b + Vector2(60, 60))
	_antaa = _sel.size() == PICK and (_kohta.x > b.x + 30.0 or _kohta.y > b.y + 30.0)
	if not _antaa:
		_nro = Paperi.lahin(_kohta)


## Näppäintoisto liikkeelle: ensimmäinen askel heti, sitten viive ja tasainen toisto.
func _askel(toiminto: String, delta: float) -> bool:
	if bot or not Input.is_action_pressed(toiminto):
		_toisto.erase(toiminto)
		return false
	if not _toisto.has(toiminto):
		_toisto[toiminto] = 0.26
		return true
	_toisto[toiminto] -= delta
	if _toisto[toiminto] <= 0.0:
		_toisto[toiminto] = 0.10
		return true
	return false


func askella(d: Vector2i) -> void:
	_valitse(_nro if _antaa else Paperi.askel(_nro, d))
	_soi("napsu", -22.0, 1.3)


func _siirra(delta: float) -> void:
	var d := Vector2i(int(_askel("right", delta)) - int(_askel("left", delta)), int(_askel("back", delta)) - int(_askel("forward", delta)))
	if d != Vector2i.ZERO:
		askella(d)


func _kirjoita(delta: float) -> void:
	if _tyo.is_empty():
		if _jono.is_empty():
			return
		_siemen += 1
		var mista := _kynan_kohta()
		var m := Paperi.viiva(_jono[0], _siemen, drunk * 3.0)
		var matka := mista.distance_to(Paperi.kohta(m, 0.0))
		_tyo = {"n": _jono[0], "m": m, "t": 0.0, "mista": mista, "kesto": clampf(matka / 2400.0, 0.24 if _syrjassa > 0.0 else 0.06, 0.24)}
		_paperi.merkit[_jono[0]] = m
	_tyo.t += delta
	if _tyo.t < _tyo.kesto:
		return
	var ennen: float = _tyo.m.osuus
	_tyo.m.osuus = minf(1.0, ennen + delta / VETO)
	if ennen <= 0.0:
		_soi("kyna", -2.0, randf_range(0.92, 1.12))
	_paperi.paivita()
	if _tyo.m.osuus >= 1.0:
		_kohta = Paperi.kohta(_tyo.m, 1.0) + Vector2(4, 4) if _jono.size() > 1 else _kohta
		_jono.pop_front()
		var n: int = _tyo.n
		_tyo = {}
		if _jono.is_empty():
			_valitse(n)
			if _sel.size() == PICK:
				_antaa = true
				_soi("napsu", -6.0, 0.9)
				_huuda("valmis", 1.0, true)


## Kynän kärki kupongilla (px): työssä viivalla, muuten osoittimen kohdalla; humalassa käsi vapisee.
func _kynan_kohta() -> Vector2:
	if not _tyo.is_empty():
		if _tyo.t < _tyo.kesto:
			return (_tyo.mista as Vector2).lerp(Paperi.kohta(_tyo.m, 0.0), smoothstep(0.0, 1.0, float(_tyo.t) / float(_tyo.kesto)))
		return Paperi.kohta(_tyo.m, _tyo.m.osuus)
	var p := _kohta
	if _antaa:
		p = Paperi.ruutu(39).get_center() + Vector2(300, 60)
	return p + Vector2(sin(_t * 2.3) + 0.5 * sin(_t * 5.1 + 1.0), 0.8 * sin(_t * 1.9 + 2.0) + 0.4 * sin(_t * 4.3)) * 26.0 * drunk


# --- Uusi kuponki ------------------------------------------------------------------------------------------------------------

const RYPPY := [0.34, 0.86, 1.22, 1.50]  # käsi kupongilla, pallona, käsi irtoaa, takaisin
const PALLO := Vector3(-0.052, 0.034, 0.022)  # pallon keskikohta kupongin kehyksessä


func _rypista() -> void:
	if not _tyo.is_empty():
		_tyo = {}
	_uusi("ryppy")
	_viesti_t = 0.0
	_uusia += 1
	_paperi.korosta(0)
	_huuda("uusi", 0.9 if _uusia < 3 else 0.5, true)


## Rypistävän käden paikka tason kehyksessä: kupongille, nosto ja vienti vasemmalle.
func _pallon_paikka() -> Vector3:
	var a := KUPONKI + PALLO
	var u := smoothstep(RYPPY[1] - 0.10, RYPPY[2], _vt)
	return a.lerp(Vector3(-0.185, 0.052, 0.040), u) + Vector3(0, 0.030 * sin(PI * u), 0)


func _ryppy(delta: float) -> void:
	for t: float in [RYPPY[0], RYPPY[0] + 0.13, RYPPY[0] + 0.27, RYPPY[0] + 0.40]:
		if _hetki(t, delta):
			_soi("rutina", -4.0, randf_range(0.8, 1.25))
	if _vt < RYPPY[2]:  # sen jälkeen arkki on jo uusi kuponki
		(_arkki.material_override as ShaderMaterial).set_shader_parameter("ryppy", smoothstep(RYPPY[0], RYPPY[1], _vt))
	if _hetki(RYPPY[2], delta):
		_pudota()
	if _vt >= RYPPY[3]:
		_uusi("taytto")
		_vt = 1.0


## Rypistetty kuponki putoaa tason vasempaan laitaan muiden viereen, ja seuraava tulee täytettäväksi.
func _pudota() -> void:
	var a := Esineet.arkki(get_node("Taso"), _tyhja.vp.get_texture())
	var m := a.material_override as ShaderMaterial
	m.set_shader_parameter("ryppy", 1.0)
	m.set_shader_parameter("pallo", Vector3.ZERO)
	m.set_shader_parameter("siemen", float(_uusia))
	var i := _pallot.size()
	var loppu := Vector3(-0.300 - 0.045 * (i % 4) + 0.012 * (i / 4), 0.017, 0.035 - 0.044 * ((i * 2 + i / 4) % 3))
	_pallot.append([a, _pallon_paikka(), loppu, 0.0])
	_soi("rutina", -12.0, 1.5)
	_paperi.merkit.clear()
	_paperi.paivita()
	(_arkki.material_override as ShaderMaterial).set_shader_parameter("ryppy", 0.0)
	# Muut numerot uuteen kuponkiin
	_jono.assign(_sel)


# --- Kuponki käteen -----------------------------------------------------------------------------------------------------------

const KOHO := 0.015  # sormet laidan alla: käsi jää tämän verran tason yläpuolelle
const VIENTI := [0.42, 0.86, 1.50, 2.25]  # kynä pidikkeessä, käsi kupongilla, kuponki silmien edessä, loppu


func _vie(delta: float) -> void:
	if _hetki(VIENTI[0], delta):
		_soi("napsu", -3.0, 0.7)
		_soi("ketju", -7.0, 0.9)
	if _hetki(VIENTI[1], delta):
		_soi("paperi", -4.0, 1.1)
		_sano("Rivi: %s" % "  ".join(selected().map(func(n: int) -> String: return str(n))), 2.0)
	if _vt >= VIENTI[3]:
		_valmis = true
		_quit()


# --- Näkymä --------------------------------------------------------------------------------------------------------------------

func _tasolla_tf(t: Transform3D) -> Transform3D:
	return Transform3D(TASO, Vector3.ZERO) * t


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	return a.bezier_interpolate(b, c, d, t)


## Kuponki lokerosta tasolle: ensin ylös lokerosta, sitten kaaressa alas kääntyen vaakaan.
func _oton_tf(u: float) -> Transform3D:
	var a := _pisteesta(Esineet.lokerossa(LOTTO_X, 4)) * Transform3D(Basis(), Vector3(0, 0.0012, 0))
	var b := _tasolla_tf(Transform3D(Basis(), KUPONKI))
	var p := _bezier(a.origin, a.origin + a.basis.x * 0.20 + Vector3(0, 0, 0.03), b.origin + TASO.y * 0.17 + Vector3(0.02, 0, 0.02), b.origin, u)
	return Transform3D(a.basis.slerp(b.basis, smoothstep(0.30, 0.92, u)), p)


## Kuponki luettavaksi silmien eteen.
func _nayton_tf() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.055, 0.265, 0.045))


func _kupongin_tf() -> Transform3D:
	var tassa := _tasolla_tf(Transform3D(Basis(), KUPONKI))
	match _vaihe:
		"ota":
			return _oton_tf(smoothstep(0.0, 1.0, (_vt - OTTO[0]) / (OTTO[1] - OTTO[0])))
		"vie":
			return _vali(tassa, _nayton_tf(), smoothstep(VIENTI[1] + 0.05, VIENTI[2], _vt))
		"ryppy":
			if _vt < RYPPY[2]:
				return _tasolla_tf(Transform3D(Basis(), KUPONKI + _pallon_paikka() - (KUPONKI + PALLO)))
	return tassa


func _asettele(_delta: float) -> void:
	_arkki.transform = _kupongin_tf()
	var m := _arkki.material_override as ShaderMaterial
	m.set_shader_parameter("pallo", PALLO)
	# Oikea laita on koholla, kun sormet ovat sen alla
	var koh := 0.0
	if _vaihe == "ota":
		koh = KOHO * smoothstep(OTTO[1] - 0.25, OTTO[1], _vt) * (1.0 - smoothstep(OTTO[1] + 0.02, OTTO[2], _vt))
	elif _vaihe == "vie":
		koh = KOHO * smoothstep(VIENTI[1] - 0.16, VIENTI[1], _vt) * (1.0 - smoothstep(VIENTI[1] + 0.05, VIENTI[2], _vt))
	m.set_shader_parameter("kohotus", koh)
	m.set_shader_parameter("notko", 0.004 if _vaihe == "vie" and _vt > VIENTI[2] - 0.2 else 0.0)
	_otettu.visible = _vaihe == "ota" and _vt < OTTO[0]
	_arkki.visible = not _otettu.visible
	var alla: bool = _vaihe != "ota" or _vt > OTTO[1]
	_alla.visible = alla
	(_alla.get_meta("toinen") as Node3D).visible = alla


func _nayta(delta: float) -> void:
	_asettele(delta)
	_katsele(delta)
	_paperi.korosta(_nro if _vaihe == "taytto" and not _antaa and _jono.is_empty() else 0)
	_kehys = _kynan_kehys()
	_kyna.transform = _kehys
	var inv := Transform3D(TASO, Vector3.ZERO).affine_inverse()
	Esineet.ripusta(_ketju, inv * (_kehys * Vector3(0, Esineet.KYNA_L, 0)), Esineet.PIDIKE + Esineet.LENKKI)
	_nojaus = move_toward(_nojaus, 1.0 if _vaihe == "taytto" else 0.0, delta / 0.5)
	_omat.siirto = _omat.katse().inverse() * (SILMA + HARTIAT + _kurotus() - eye)


var _nojaus := 0.0  # kirjoittaessa hartiat kupongin yllä (rajaus on niin tiukka, etteivät ne näy)


## Hartiat tulevat mukana, kun käsi tekee työtä: suora käsivarsi olisi nivelrajoilla ja vartalo korjaisi asentoa joka ruudussa.
func _kurotus() -> Vector3:
	if _vaihe != "ota":
		return Vector3(0, -0.03, -0.08) * smoothstep(0.0, 1.0, _nojaus)
	return Vector3(0, 0.03, -0.10) * smoothstep(0.0, OTTO[0] * 0.8, _vt) * (1.0 - smoothstep(OTTO[0] + 0.15, OTTO[1], _vt))


func _rajaukset() -> Dictionary:
	var c := tasolla(Vector3(-0.001, 0.0, -0.019))
	return {
		"piste": [Vector3(0.01, 0.62, 0.28), Vector3(0.05, 0.17, -0.13), 60.0],
		"ruudukko": [SILMA, c, 8.0],
		"kaikki": [SILMA + Vector3(-0.02, 0.06, 0.02), tasolla(Vector3(-0.02, 0, 0.005)), 42.0],
		"nayta": [Vector3(0.01, 0.62, 0.32), Vector3(0.05, 0.24, 0.02), 42.0],
	}


func _kuvakulma() -> Array:
	var n := "ruudukko"
	match _vaihe:
		"ota":
			n = "piste"
		"ryppy":
			n = "kaikki" if _vt < RYPPY[2] else "ruudukko"
		"vie":
			n = "kaikki" if _vt < VIENTI[1] else "nayta"
	_rajaus = n
	return _rajaukset()[n]


# --- Kädet ---------------------------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	return HUUDOT


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "lepo"


## "lepo": kämmen alaspäin, käden luu kehyksen origossa. Kynä, kupongin laita ja paperipallo pinsettiotteella.
func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	var o: Array = OTTEET[malli]
	if malli != "lepo":
		var lisa := {"etu": o[2], "muut": o[3], "kallistus": o[6] if is_nan(kallistus) else kallistus}
		if malli == "kyna":
			lisa["sivu"] = SIVU
		var p := Ote.pinch_fit(_omat.hahmo, lr, o[0], lisa)
		var k := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
		var f := Basis(Vector3.BACK, PI) if (bool(o[5]) if kaanto < 0 else kaanto == 1) else Basis()
		return {"rots": Ote.osittain(_omat.hahmo, p.rots, 1.0, 0.85), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": p.rots,
			"kasi": Transform3D(Basis(Vector3.RIGHT, k) * f, o[1]) * Transform3D(p.obj_basis, p.center).affine_inverse()}
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var y := -(g.n as Vector3)
	var z := -(g.f as Vector3)
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, lepokasi.sormet, lepokasi.peukalo), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(y.cross(z).normalized(), y, z).transposed(), Vector3.ZERO)}


const ODOTUS := Vector3(0.140, 0, 0.050)  # kynäkäsi, kun vasen rypistää
const SYRJA := Vector3(0.088, 0, 0.022)


## Kun pelaaja miettii hetken, käsi väistyy ruudukon päältä; seuraava liike tuo sen heti takaisin.
func _katsele(delta: float) -> void:
	if _vaihe != "taytto" or not _tyo.is_empty() or not _jono.is_empty() or _kohta != _viime_kohta or _vt < 0.6:
		_katselu = 0.0
	_viime_kohta = _kohta
	_katselu += delta
	_syrjassa = move_toward(_syrjassa, 1.0 if _katselu > 0.8 else 0.0, delta / (0.45 if _katselu > 0.8 else 0.16))


## Kynäkäden kehys: kärki origossa, +Y runkoa pitkin. Pidikkeessä kynän oma asento, kupongilla kirjoitusasento.
func _kynan_kehys() -> Transform3D:
	var pidossa := _tasolla_tf(Transform3D(Basis(), Esineet.PIDIKE) * pidikkeessa())
	if _vaihe == "ota" or (_vaihe == "vie" and _vt >= VIENTI[0]):
		_kyna_p = Vector3.INF
		return pidossa
	var p := KUPONKI + Paperi.metreina(_kynan_kohta())
	var ylos := 0.008
	var paperissa := false
	if _vaihe == "ryppy":
		p = ODOTUS
		ylos = 0.049
	elif _vaihe == "vie":
		p = Vector3(0.10, 0, 0.0)
	elif not _tyo.is_empty():
		paperissa = _tyo.t >= _tyo.kesto
		ylos = 0.0 if paperissa else 0.008 * (1.0 - smoothstep(0.5, 1.0, float(_tyo.t) / float(_tyo.kesto)))
	elif _antaa:
		ylos = 0.012
	if _syrjassa > 0.0 and not paperissa:
		p = p.lerp(SYRJA, smoothstep(0.0, 1.0, _syrjassa))
		ylos += 0.018 * _syrjassa
	p.y = KUPONKI.y + ylos
	if _kyna_p == Vector3.INF:
		_kyna_p = p
	_kyna_p = p if paperissa else _kyna_p.lerp(p, 0.40 if bot else 1.0 - exp(-30.0 * get_process_delta_time()))
	var kirjoitus := _tasolla_tf(kynakehys(_kyna_p))
	if _vaihe == "vie":
		var u := smoothstep(0.0, VIENTI[0], _vt)
		var t := _vali(kirjoitus, pidossa, u)
		t.origin += (pidossa.basis.y * 0.9 + Vector3(0, 0.2, 0)) * 0.035 * sin(PI * pow(u, 1.8))
		return t
	if _vaihe == "taytto" and _vt < 0.55:  # pidikkeestä kupongille
		var u := smoothstep(0.0, 0.55, _vt)
		var t := _vali(pidossa, kirjoitus, u)
		t.origin += pidossa.basis.y * 0.035 * sin(PI * pow(u, 0.55))
		return t
	return kirjoitus


## Kynä pidikkeessä pyöräytettynä niin, että sama ote käy siihen.
var pidike_kierto := 11.0 * TAU / 24.0


func pidikkeessa() -> Transform3D:
	var t := Esineet.kynan_paikka()
	return Transform3D(t.basis * Basis(Vector3.UP, pidike_kierto), t.origin)


func kynakehys(p: Vector3) -> Transform3D:
	var y := kyna_akseli.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Transform3D(Basis(Vector3.UP, -(p.x - 0.03) * kyna_seuraa) * Basis(y, kyna_kierto) * Basis(x, y, x.cross(y)), p)


## Kupongin oikean laidan ote: +X paperin normaali, +Y ulos paperista.
static func laitakehys(kuponki: Transform3D, koh := 0.0, kierre_nyt := 0.0) -> Transform3D:
	return kuponki * Transform3D(Basis(Vector3.UP, kierre_nyt) * Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(Paperi.MITAT.x / 2.0, koh, 0.004))


var kierre := deg_to_rad(-40.0)  # lokerossa sormet tulevat kupongin yläreunaan sivulta: käsi kiertyy arkin normaalin ympäri vedon aikana


func _kaden_kohde() -> Array:
	if _vaihe == "ota" and _vt < OTTO[2]:
		var t := _oton_tf(0.0) if _vt < OTTO[0] else _kupongin_tf()
		return ["laita", "laita", laitakehys(t, KOHO * smoothstep(OTTO[1] - 0.25, OTTO[1], _vt),
			kierre * (1.0 - smoothstep(OTTO[0] + 0.25, OTTO[1] - 0.05, _vt))), OTTO[0] - 0.02]
	if _vaihe == "vie" and _vt >= VIENTI[0] + 0.02:
		return ["laita2", "laita", laitakehys(_kupongin_tf(), KOHO * (1.0 - smoothstep(VIENTI[1] + 0.05, VIENTI[2], _vt))), VIENTI[1] - VIENTI[0] - 0.04]
	return ["kyna", "kyna", _kehys, OTTO[3] - OTTO[2] - 0.02]


func lepokehys(p: Vector3, kaanto: float) -> Transform3D:
	return _tasolla_tf(Transform3D(Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, lepokasi.nokka) * Basis(Vector3.BACK, lepokasi.kallistus), p + Vector3(0, lepokasi.korkeus, 0)))


func _vasemman_kohde() -> Array:
	if _vaihe == "ryppy" and _vt < RYPPY[2] + 0.02:
		return ["pallo", "pallo", _tasolla_tf(Transform3D(Basis(), _pallon_paikka())), RYPPY[0]]
	if _vaihe == "ota" and _vt < OTTO[1] - 0.1:
		return []
	var p := Vector3(lepokasi.x, 0.0, lepokasi.z)
	if _vaihe == "vie" and _vt > VIENTI[1] - 0.1:
		return ["sivuun", "lepo", lepokehys(p + Vector3(-0.07, 0, 0.02), lepokasi.kaanto), 0.35]
	return ["lepo", "lepo", lepokehys(p, lepokasi.kaanto), 0.35]


## Kädet tulevat tason etureunan yli, eivät tason läpi.
func _piilokasi(lr := "_r") -> Transform3D:
	if lr == "_l":
		return lepokehys(Vector3(-0.28, 0.07, 0.36), -0.3)
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3(0.30, 0.10, 0.50))


# --- Käyttöliittymä ja äänet -----------------------------------------------------------------------------------------------------

func _tilanne() -> String:
	if _vaihe == "vie":
		return ""
	var r := " · " + "  ".join(selected().map(func(n: int) -> String: return str(n))) if not _sel.is_empty() else ""
	return "Lotto %d/%d%s" % [_sel.size(), PICK, r]


func _ohjeteksti() -> String:
	var pois := "%s jätä kesken" % Lopetus.cap()
	if _vaihe == "taytto":
		if _antaa:
			return "%s vie kupongin kassalle   %s %s takaisin ruudukkoon   %s" % [Settings.cap("interact"), Settings.pair("left", "right"), Settings.pair("forward", "back"), pois]
		var e := "uusi kuponki" if _nro in _sel else "viiva"
		var loput := "%s arvo loput" % Settings.cap("bell") if _sel.size() < PICK else "%s vie kassalle" % Settings.cap("jump")
		return "[Hiiri] tai %s %s numero   %s %s   %s   %s" % [Settings.pair("left", "right"), Settings.pair("forward", "back"), Settings.cap("interact"), e, loput, pois]
	return pois if _vaihe == "ota" else ""


## Puhekupla ei peitä ruudukkoa A.
func _hud_esteet(s: Vector2) -> Array:
	if _rajaus == "ruudukko":
		var r := Rect2(_ruudulla(tasolla(KUPONKI + Paperi.metreina(Vector2(Paperi.RX, Paperi.RY) * Paperi.MM))), Vector2.ZERO)
		return [r.expand(_ruudulla(tasolla(KUPONKI + Paperi.metreina(Vector2(Paperi.RX + Paperi.RW, Paperi.RY + Paperi.RH) * Paperi.MM))))]
	var k := Rect2(_ruudulla(_arkki.transform.origin), Vector2.ZERO)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			k = k.expand(_ruudulla(_arkki.transform * Vector3(x * Paperi.MITAT.x, 0, z * Paperi.MITAT.y)))
	var pidike := Rect2(_ruudulla(tasolla(Esineet.PIDIKE)), Vector2.ZERO).expand(_ruudulla(_kyna.transform * Vector3(0, Esineet.KYNA_L, 0)))
	return [k.grow(24.0), pidike.grow(30.0), Rect2(s.x * 0.36, s.y * 0.30, s.x * 0.28, s.y * 0.45)]


func _aanitaulu() -> Dictionary:
	return {
		"kyna": [[[1500.0, 0.06, 34.0], [420.0, 0.10, 60.0]], 0.42, 17.0, 0.16],
		"paperi": [[[180.0, 0.05, 12.0]], 0.42, 6.5, 0.55],
		"rutina": [[[900.0, 0.06, 50.0], [2300.0, 0.05, 70.0]], 0.62, 24.0, 0.18],
		"napsu": [[[1900.0, 0.35, 160.0], [3100.0, 0.20, 220.0], [760.0, 0.20, 120.0]], 0.15, 300.0, 0.05],
		"ketju": [[[5200.0, 0.16, 26.0], [6900.0, 0.12, 34.0], [4100.0, 0.10, 20.0]], 0.16, 40.0, 0.30],
	}
