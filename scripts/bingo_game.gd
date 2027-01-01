extends "res://scripts/kasipeli.gd"
## Bingoilta City Bingossa (#111 idea 16): pelaaja istuu bingosalin pöydässä omin käsin, bingotussi oikeassa kädessä. Peli on salin
## (bingohalli.gd) pelipaikan lapsena: origo oman lipun keskellä pöydän pinnalla, +X oikealle, +Z istujaan. Säännöt ovat bingo_arvonta.gd:ssä.
##   "alku"      – kuuluttaja kertoo kierroksen kuvion ja palkinnon; E aloittaa.
##   "peli"      – pallokone arpoo numeron muutaman sekunnin välein. Tussi liikkuu hiirellä vapaasti tai liikenäppäimillä ruudusta toiseen, E
##                 leimaa. Q pohjassa katse nousee numerotauluun, jossa ovat kaikki huudetut. Hyppy huutaa BINGO.
##   "tarkistus" – oma bingo: tussin kärki kulkee rivin yli ja numerot luetaan, emäntä tuo palkinnon. Muun voitto: hän nousee käsi pystyssä.
##   "tulos", "vaihto" (käytetty lippu syliin, alla seuraava), "loppu".
## Muste ei lähde pois: huutamaton numero ei kelpaa, ja väärä huuto kääntää koko salin päät. Naapurit vihjaavat leimaamatta jääneestä
## numerosta ja kertovat, kun heiltä itseltään puuttuu enää yksi. Humalassa (drunk) tussi heiluu.
## tulos(): {"quit", "voitot": [bool, bool], "vaarat": int, "kierroksia": int}.

const Arvonta := preload("res://scripts/bingo_arvonta.gd")
const Halli := preload("res://scripts/bingohalli.gd")
const Lippu := preload("res://scripts/bingo_lippu.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const VARI := [Color(0.86, 0.20, 0.17), Color(0.95, 0.74, 0.12), Color(0.90, 0.90, 0.88), Color(0.16, 0.58, 0.32), Color(0.20, 0.36, 0.78)]
const KUTSUT := {7: "onnennumero", 11: "tikku ja tikku", 13: "ei pelätä", 22: "kaksi joutsenta", 33: "kolmoset", 44: "neloset", 50: "puoli sataa",
	55: "viitoset", 66: "kuutoset", 75: "viimeinen lamppu", 1: "ihan ensimmäinen"}
const HUUDOT := {
	"alku": [["isäntä", "Hyvää iltaa, City Bingo! Tussit esiin."], ["isäntä", "Tervetuloa. Emännällä on lippuja, jos loppuu."]],
	"alku2": [["isäntä", "Toinen kierros: kaksi riviä samalla kortilla."]],
	"ohje": [["martta", "Tussi vaan numeron päälle ja painat. Muste ei lähde pois."], ["", "Taulusta näet, jos joku meni ohi."]],
	"vaara_leima": [["martta", "Tuota ei kyllä huudettu."], ["", "Voi voi. Se on siinä nyt."], ["veikko", "Leimaa se vaan täyteen, niin tulee tapetti."]],
	"vaara_huuto": [["isäntä", "Ei ole bingoa. Jatketaan."], ["isäntä", "Tarkistakaa rivi. Peli jatkuu."]],
	"vaara_huuto2": [["veikko", "Meni kahvit väärään kurkkuun."], ["raili", "Ensikertalainen."], ["", "Shh!"]],
	"leimaamatta": [["isäntä", "Rivi on huudettu, mutta leimat puuttuvat."], ["martta", "Leimaa ensin, sitten vasta huudat!"]],
	"oma": [["isäntä", "Bingo! Luetaan rivi."]],
	"oikein": [["isäntä", "Oikein on! Emäntä tuo palkinnon."]],
	"onnea": [["bingoemäntä", "Onneksi olkoon! Olkaa hyvä."], ["bingoemäntä", "Siinä. Ensi kerralla taas."]],
	"kateus": [["veikko", "Aloittelijan tuuri."], ["raili", "Kakskytä vuotta oon käyny, ja tuo vie kahvit."], ["eila", "Hyvä! Mulle ois kelvannu se makkara."],
		["aune", "No niin. Taas yhet kahvit meni."], ["martta", "Enkö mä sanonu, että tämä pöytä on onnenpöytä!"]],
	"voittaja": [["", "BINGO!"]],
	"havio": [["bingoemäntä", "Oikein on. Onneksi olkoon!"], ["isäntä", "Oikein on. Kiitos pelistä."]],
	"juttu": [["eila", "Hiljaa nyt, en kuule numeroita."], ["veikko", "Mulla on näissä vaan reunat täynnä."], ["raili", "Tuo peikko tuo aina onnea."],
		["aune", "Viimeks voitin sokeripaketin."], ["martta", "Kahvi on tauolla parempaa."], ["", "Tule nyt, tule nyt."]],
	"loppu": [["isäntä", "Kiitos pelaajille. Huomenna taas viideltä."]],
}
const SILMA := Vector3(0, 0.40, 0.22)  # silmä kumartuneena lipun ylle
const HARTIAT := Vector3(-0.03, 0.07, 0.0)  # oma vartalo tästä silmästä; se pysyy paikallaan, kun vain pää nousee katsomaan saliin
var OTTEET := {
	"tussi": [0.0152, Vector3(0, 0.080, 0), [0.7, 0.75, 0.25], LOYSA, 10, true, 0.0, Vector3(1.0, 0.05, 0.1)],
	"veto": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, 0.1, 0.2)],
	"lepo": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, 0.1, 0.2)],
}
const KUPPI := Vector3(-0.392, 0, -0.140)
var tussi_akseli := Vector3(0.5, 1.0, 0.25)  # tussin kallistus: pää pelaajaan ja oikealle, kärki ruudussa
var tussi_seuraa := 2.0  # käden kääntö kohteen x:n mukaan (rad/m)
var tussi_kierto := TAU / 6.0  # otteen kohta rungon ympäri (rad)
## Lepäävä käsi: käden luun korkeus pöydästä, nokka ylös (rad), kallistus (rad, + = peukalon puoli ylös), sormien ja peukalon koukistus
var lepokasi := {"korkeus": 0.0355, "nokka": 0.30, "kallistus": 0.0125, "sormet": 0.97, "peukalo": 0.0, "x": -0.300, "z": 0.090, "kaanto": -0.15}

var halli: Node3D  # bingohalli.gd
var siemen := -1  # >= 0: sama arvonta joka kerta (testi)
var bot := false  # testi: kiinteä askel ja syöte ohjelmasta
var liike := Vector2.ZERO  # testi: tussin liike (m/s)
var katso := false  # testi: katse tauluun
var a: RefCounted  # bingo_arvonta.gd

var _vaihe := "alku"
var _vt := 0.0
var _kohta := Vector3(0.0, 0, 0.0)  # tussin kohde lipulla
var _leimaus := -1.0  # painalluksen aika
var _leimattu := false
var _leimakohta := Vector3.ZERO
var _kutsu_t := 0.0
var _toisto := {}
var _arkit: Array = []  # [{"lippu", "mesh"}, ...]: päällimmäinen ensin
var _tussi: Node3D
var _voitot: Array = []
var _vaarat := 0
var _voittaja := ""  # "" = pelaaja
var _kortti := -1  # voittokortti
var _luettavat: Array = []
var _luettu := 0
var _tuotu := false
var _vaara_t := 0.0
var _vihje: Array = []
var _vihje_t := 0.0
var _juttu_t := 9.0
var _yksi_puuttuu := {}
var _loppunut := false
var _kolina_t := 0.0
var _pallo_t := 9.0


func _init() -> void:
	super()
	_rajaus = "alku"
	kumarrus = 0.10


func _start() -> void:
	super()
	_omat.siirto = HARTIAT
	_omat.kaanto = 0.0  # vartalo istuu paikallaan, vain pää kääntyy
	_cam.near = 0.05
	a = Arvonta.new(siemen)
	for i in 2:
		var l: Control = Lippu.luo(self)
		var mi := MeshInstance3D.new()
		mi.name = "Lippu"
		mi.mesh = Halli.lippuverkko()
		mi.material_override = Halli.lippuaine(l.vp.get_texture())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_arkit.append({"lippu": l, "mesh": mi})
	_arkit[0].mesh.position.y = 0.0016
	_arkit[1].mesh.transform = Transform3D(Basis(Vector3.UP, -0.006), Vector3(0.0012, 0.0008, 0.0010))
	_tussi = Halli.tussi(self)
	Halli.korkki(self, Vector3(0.262, 0, -0.105))
	Halli.peikko(self, Vector3(-0.262, 0, -0.130)).rotation.y = 0.35
	var e := S.Era.new()
	Ravintola.kahvikuppi(e, KUPPI, 150.0)
	e.valmis(self, "Oma kuppi")
	isanta = {"nimi": "Kuuluttaja", "solmu": halli.kuuluttaja}
	halli.emanta_kotiin()
	halli.voittaja = ""
	halli.katsokaa(Vector3.ZERO, 0.0)
	halli.naytto(0)
	_uusi_kierros(0)
	_arkit[1].lippu.uusi([], 1)
	var tausta: Variant = Sfx.loop_on(self, "tausta_baari", -27.0)
	if tausta != null:
		tausta.position = Vector3(0, 0.5, -1.5)
	_huuda("alku", 1.0, true, true)


func _exit_tree() -> void:
	if is_instance_valid(halli):
		halli.puhaltaa = false
		halli.voittaja = ""
		halli.katsokaa(Vector3.ZERO, 0.0)
		halli.emanta_kotiin()
		halli.taulu.tyhjenna()
		halli.naytto(0)
	super()


func tulos() -> Dictionary:
	return {"quit": not _loppunut, "voitot": _voitot.duplicate(), "vaarat": _vaarat, "kierroksia": _voitot.size()}


# --- Testin rajapinta ---------------------------------------------------------------------------------------------------------

func phase() -> String:
	return _vaihe


func round_i() -> int:
	return a.kierros


func called() -> Array:
	return a.jarjestys.slice(0, a.n)


func story() -> String:
	return _viesti if _viesti_t > 0.0 else ""


func press() -> void:
	_action()


## Tussi ruudun (kortti, rivi, sarake) keskelle.
func kohdista(k: int, r: int, c: int) -> void:
	_kohta = Lippu.piste(k, r, c)


## Ruudun sivun pituus ruudulla (px).
func cell_px() -> float:
	var p := _ruudulla(Lippu.piste(1, 2, 2))
	return minf(p.distance_to(_ruudulla(Lippu.piste(1, 2, 3))), p.distance_to(_ruudulla(Lippu.piste(1, 3, 2))))


# --- Kulku ------------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0


func _process(delta: float) -> void:
	if not _done and not bot:
		if Input.is_action_just_pressed("jump"):
			huuda_bingo()
	super(1.0 / 60.0 if bot else delta)


## Kierroksen kortit ja arvonta; arkki = lippu, johon numerot painetaan (vaihdossa alla oleva).
func _uusi_kierros(i: int, arkki := 0) -> void:
	a.uusi_kierros(i)
	_arkit[arkki].lippu.uusi(a.kortit, i)
	halli.taulu.tyhjenna()
	halli.naytto(0)
	_voittaja = ""
	_kortti = -1
	_yksi_puuttuu.clear()
	_vihje = []


func _sarja() -> Dictionary:
	return Arvonta.ROUNDS[a.kierros]


func _peli(delta: float) -> void:
	_vt += delta
	_pallo_t += delta
	if _vaara_t > 0.0:
		_vaara_t -= delta
		if _vaara_t <= 0.0 and _vaihe == "peli":
			halli.katsokaa(Vector3.ZERO, 0.0)
	for x: Dictionary in _arkit:
		x.lippu.askel(delta)
	halli.puhaltaa = _vaihe == "peli"
	match _vaihe:
		"peli":
			_pelaa(delta)
		"tarkistus":
			_tarkista(delta)
		"vaihto":
			_vaihda()
		"tulos":
			if _voittaja == "" and _vt > 2.8 and _vt - delta <= 2.8:
				_huuda("kateus", 1.0, true)
		"loppu":
			if _vt > 14.0:
				_quit()
	if _leimaus >= 0.0:
		_leima(delta)


func _action() -> void:
	match _vaihe:
		"alku":
			if _vt > 0.5:
				_uusi("peli")
				_kutsu_t = 1.6
				_vihje_t = 6.0
				_juttu_t = 11.0
				if a.kierros == 0:
					_huuda("ohje", 1.0, true)
		"peli":
			_paina()
		"tulos":
			if _vt > 0.6:
				if a.kierros + 1 < Arvonta.ROUNDS.size():
					halli.siivoa_palkinnot()
					halli.emanta_kotiin()
					halli.voittaja = ""
					halli.katsokaa(Vector3.ZERO, 0.0)
					_sano("", 0.0)
					_uusi_kierros(a.kierros + 1, 1)
					_uusi("vaihto")
				else:
					var n := _voitot.count(true)
					_sano(["Ilta on ohi. Tällä kertaa onni oli muiden pöydissä.", "Ilta on ohi: yksi voitto kainalossa.",
						"Ilta on ohi: molemmat kierrokset sinulle. Sali mulkoilee."][n], 99.0)
					_huuda("loppu", 1.0, true, true)
					halli.voittaja = ""
					halli.katsokaa(Vector3.ZERO, 0.0)
					halli.emanta_takaisin(_voittaja)
					_loppunut = true
					_uusi("loppu")
		"loppu":
			if _vt > 0.6:
				_quit()


# --- Numerot ja leimat ------------------------------------------------------------------------------------------------------------------

func _pelaa(delta: float) -> void:
	_siirra(delta)
	_kolina_t -= delta
	if _kolina_t <= 0.0:  # pallot kolisevat kammiossa
		_kolina_t = randf_range(0.05, 0.16)
		_soi("pallo", -31.0 if not _katsoo_ylos() else -26.0, randf_range(0.85, 1.25))
	if not a.huuto.is_empty():
		a.huuto.viive -= delta
		if a.huuto.viive <= 0.0:
			_muu_voitti(a.huuto.nimi)
			return
	_kutsu_t -= delta
	if _kutsu_t <= 0.0:
		_kutsu_t = float(_sarja().vali)
		_kutsu()
	_juttu_t -= delta
	if _juttu_t <= 0.0:
		_juttu_t = randf_range(11.0, 17.0)
		_huuda("juttu", 0.8)
	_vihje_t -= delta
	if _vihje_t <= 0.0:
		_vihje_t = 1.0
		var u: Array = a.unohtunut()
		if not u.is_empty() and int(u[3]) >= 3:
			_vihje = u
			_vihje_t = 9.0
			_huuda("vihje", 1.0, true)


func _kutsu() -> void:
	var num: int = a.kutsu()
	if num == 0:
		return
	_pallo_t = 0.0
	halli.taulu.syty(num)
	halli.naytto(num)
	halli.nosta(num)
	_soi("numero", -15.0, 0.92 + 0.05 * ((num - 1) / 15))
	for rv: Dictionary in a.salin:
		if (rv.kortit as Array).any(func(k: Array) -> bool: return num in k):
			halli.leimaa(rv.nimi)
		if not _yksi_puuttuu.has(rv.nimi) and a.puuttuu(rv.kortit) == 1:
			_yksi_puuttuu[rv.nimi] = true
			_vihje = [rv.nimi]
			_huuda("yksi", 0.7)


func _katsoo_ylos() -> bool:
	if _vaihe != "peli" or _leimaus >= 0.0:
		return false
	if bot:
		return katso
	return Input.is_action_pressed("bell") or (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _mouse_moved(rel: Vector2) -> void:
	if _vaihe == "peli" and not _katsoo_ylos():
		if _leimaus < 0.0:
			_kohta += Vector3(rel.x, 0, rel.y) * 0.16
			_rajaa()
	else:
		super(rel)


func _rajaa() -> void:
	_kohta.x = clampf(_kohta.x, -Lippu.LIPPU.x / 2.0, Lippu.LIPPU.x / 2.0)
	_kohta.z = clampf(_kohta.z, -Lippu.LIPPU.y / 2.0, Lippu.LIPPU.y / 2.0)


## Näppäintoisto liikkeelle: ensimmäinen askel heti, sitten viive ja tasainen toisto.
func _askel(toiminto: String, delta: float) -> bool:
	if bot or not Input.is_action_pressed(toiminto):
		_toisto.erase(toiminto)
		return false
	if not _toisto.has(toiminto):
		_toisto[toiminto] = 0.24
		return true
	_toisto[toiminto] -= delta
	if _toisto[toiminto] <= 0.0:
		_toisto[toiminto] = 0.085
		return true
	return false


## Yksi ruutu suuntaan d (sarakkeet kolmen kortin yli, reunan yli toiselle puolelle).
func askella(d: Vector2i) -> void:
	var nyt: Array = Lippu.osuma(_kohta, 60.0)
	if nyt.is_empty():
		nyt = [1, 2, 2]
	var x := posmod(int(nyt[0]) * 5 + int(nyt[2]) + d.x, 15)
	_kohta = Lippu.piste(x / 5, posmod(int(nyt[1]) + d.y, 5), x % 5)


func _siirra(delta: float) -> void:
	if _katsoo_ylos() or _leimaus >= 0.0:
		return
	if bot:
		_kohta += Vector3(liike.x, 0, liike.y) * delta
		_rajaa()
	var d := Vector2i(int(_askel("right", delta)) - int(_askel("left", delta)), int(_askel("back", delta)) - int(_askel("forward", delta)))
	if d != Vector2i.ZERO:
		askella(d)


## Tussin kärki lipulla: humalassa se heiluu kohteen ympärillä.
func _karki() -> Vector3:
	return _kohta + Vector3(sin(_t * 2.3) + 0.5 * sin(_t * 5.1 + 1.0), 0, 0.8 * sin(_t * 1.9 + 2.0) + 0.4 * sin(_t * 4.3)) * 0.009 * drunk


func _paina() -> void:
	if _leimaus >= 0.0 or _katsoo_ylos():
		return
	_leimaus = 0.0
	_leimattu = false
	_leimakohta = _karki()


const PAINO := [0.07, 0.13, 0.26]  # kärki paperissa, irti, ylhäällä


func _leima(delta: float) -> void:
	_leimaus += delta
	if not _leimattu and _leimaus >= PAINO[0]:
		_leimattu = true
		_soi("leima", -8.0, randf_range(0.92, 1.08))
		var o: Array = Lippu.osuma(_leimakohta, 14.0)
		if o.is_empty():
			_arkit[0].lippu.leimaa(_leimakohta, randf())
		else:
			var k: int = o[0]
			var i: int = int(o[1]) * 5 + int(o[2])
			if not a.leimat[k][i]:
				a.leimat[k][i] = true
				# Läikkä pysyy omassa ruudussaan, vaikka kärki osui reunaan
				var c := Lippu.piste(k, o[1], o[2])
				var v := Lippu.RUUTU / Lippu.PXM * 0.16
				_arkit[0].lippu.leimaa(c + (_leimakohta - c).clamp(Vector3(-v, 0, -v), Vector3(v, 0, v)), randf())
				if not a.huudetut.has(a.kortit[k][i]):
					_sano("Hups: numeroa %d ei ole huudettu. Muste ei lähde pois." % a.kortit[k][i], 2.6)
					_huuda("vaara_leima", 0.8, true)
				elif a.bingo_card() == k:
					_kipinoi(c, 8)
	if _leimaus >= PAINO[2]:
		_leimaus = -1.0


# --- BINGO ----------------------------------------------------------------------------------------------------------------------------------

func huuda_bingo() -> void:
	if _vaihe != "peli" or _leimaus >= 0.0:
		return
	_soi("poyta", -10.0)
	var k: int = a.bingo_card()
	var paa: Vector3 = halli.to_local(to_global(eye))
	if k < 0:
		_vaarat += 1
		_shake = 0.8
		_vaara_t = 2.2
		Sfx.palaute("virhe", -6.0)
		halli.katsokaa(paa, 1.0)
		if a.leimaamaton() >= 0:
			_sano("Rivi on huudettu, mutta leimat puuttuvat. Leimaa ensin.", 3.2)
			_huuda("leimaamatta", 1.0, true)
		else:
			_sano("Ei ole bingoa. Koko sali kääntyy katsomaan.", 3.2)
			_huuda("vaara_huuto" if randf() < 0.6 else "vaara_huuto2", 1.0, true)
		return
	_voittaja = ""
	_kortti = k
	a.huuto = {}
	_luettavat.clear()
	for s: Array in a.rivit(a.kortit[k], a.leimat[k]).slice(0, a.tarvitaan()):
		_luettavat.append_array(s)
	_luettu = 0
	_tuotu = false
	halli.katsokaa(paa, 1.0)
	Sfx.palaute("onnistuminen", -4.0)
	_pop("BINGO!", Lippu.piste(k, 0, 2), Color(1.0, 0.85, 0.3), 64)
	_huuda("oma", 1.0, true, true)
	_uusi("tarkistus")


func _muu_voitti(nimi: String) -> void:
	_voittaja = nimi
	_tuotu = false
	halli.voittaja = nimi
	halli.katsokaa((halli.pelaajat[nimi] as Node3D).position + Vector3(0, 0.75, 0), 1.0, nimi)
	Sfx.palaute("havio", -6.0)
	_huuda("voittaja", 1.0, true)
	_uusi("tarkistus")


func _lukuvali() -> float:
	return 0.46 if _luettavat.size() <= 5 else 0.32


func _tarkista(_delta: float) -> void:
	if _voittaja != "":
		if not _tuotu and _vt > 1.0:
			_tuotu = true
			var nimi := _voittaja
			halli.tuo_palkinto("kahvi" if a.kierros == 0 else "kortti", nimi, func() -> void:
				if is_instance_valid(self) and _vaihe == "tarkistus":
					_huuda("havio", 1.0, true)
					_tulokseen())
		elif _vt > 14.0:
			_tulokseen()
		return
	var luku := int((_vt - 1.1) / _lukuvali())
	if luku > _luettu and _luettu < _luettavat.size():
		var i: int = _luettavat[_luettu]
		var p := Lippu.piste(_kortti, i / 5, i % 5)
		_luettu += 1
		_soi("naputus", -12.0, randf_range(0.95, 1.05))
		_pop(Arvonta.nimi(a.kortit[_kortti][i]), p, Color(1.0, 0.93, 0.7), 40)
		if _luettu == _luettavat.size():
			_huuda("oikein", 1.0, true, true)
			_tuotu = true
			halli.tuo_palkinto("kahvi" if a.kierros == 0 else "kortti", "", func() -> void:
				if is_instance_valid(self) and _vaihe == "tarkistus":
					_huuda("onnea", 1.0, true)
					_ilme(halli.emanta, "hymy")
					_tulokseen())
	if _vt > 20.0:
		_tulokseen()


func _ilme(o: Node3D, n: String) -> void:
	if "ilmeet" in o and o.ilmeet != null:
		o.ilmeet.aseta(n)


func _tulokseen() -> void:
	_voitot.append(_voittaja == "")
	if _voittaja == "":
		Sfx.palaute("voitto", -4.0)
		Sfx.play("aplodit", -14.0)
		_sano("Oikein on! Voitit: %s." % _sarja().palkinto, 99.0)
	else:
		_sano("%s voitti: %s. Sinulta jäi %s." % [_voittaja, _sarja().palkinto, a.puuttui_teksti()], 99.0)
	_uusi("tulos")


const VAIHTO := [1.45, 2.25, 2.55]  # käsi lipulla, lippu sivussa, käsi irti
## Vasen käsi vetää käytetyn lipun pöydältä syliin: reitin päät, käden kääntö päissä, nokka (rad) ja kyynärpää (bingo_kuvat.gd --osa=veto)
var veto := {"a": Vector3(-0.21, 0.003, 0.05), "b": Vector3(-0.52, 0.03, 0.14), "ka": -0.60, "kb": 0.50, "nokka": 0.30, "kyynar": Vector3(0.9, 0.1, 0.2)}


func _vaihda() -> void:
	if _vt >= VAIHTO[2]:
		# Alla ollut lippu on nyt päällimmäinen; käytetty jäi syliin
		_arkit[0].mesh.visible = false
		_arkit.reverse()
		_uusi("alku")
		_huuda("alku2", 1.0, true, true)


# --- Näkymä ----------------------------------------------------------------------------------------------------------------------------------

func _nayta(_delta: float) -> void:
	var u := smoothstep(VAIHTO[0], VAIHTO[1], _vt) if _vaihe == "vaihto" else 0.0
	var paalla: MeshInstance3D = _arkit[0].mesh
	paalla.transform = Transform3D(Basis(Vector3.UP, 0.45 * u) * Basis(Vector3.RIGHT, -0.16 * u), Vector3(0, 0.0016, 0) + (veto.b - veto.a) * u)
	if _vaihe == "vaihto":  # loppumatka syliin: käsi on jo kuvan ulkopuolella
		paalla.position += Vector3(-0.32, 0.0, 0.10) * smoothstep(VAIHTO[1] - 0.3, VAIHTO[2], _vt)
	(paalla.material_override as ShaderMaterial).set_shader_parameter("taive", 0.02 * sin(PI * u))
	_tussi.transform = _tussi_tf()
	_omat.siirto = _omat.katse().inverse() * (SILMA + HARTIAT - eye)


func _rajaukset() -> Dictionary:
	var h := func(p: Vector3) -> Vector3: return p - Halli.PAIKKA  # salin piste pelin kehykseen
	var v: Vector3 = Vector3(0, 0.55, -1.5)
	if _voittaja != "" and is_instance_valid(halli):
		v = h.call((halli.pelaajat[_voittaja] as Node3D).position + Vector3(0, 0.98, 0))
	return {
		"alku": [Vector3(0.03, 0.48, 0.42), h.call(Vector3(0.35, 1.52, -5.2)), 44.0],
		"kortti": [SILMA, Vector3(0, 0, 0.006), 46.0],
		"sali": [Vector3(0.03, 0.50, 0.40), h.call(Vector3(0.55, 1.74, -5.2)), 33.0],
		"vaara": [Vector3(0.03, 0.48, 0.42), h.call(Vector3(-0.05, 1.12, -3.0)), 50.0],
		"voittaja": [Vector3(0.03, 0.54, 0.42), v, 36.0],
		"tulossa": [Vector3(0.02, 0.55, 0.24), h.call(halli.emanta.position + Vector3(0, 1.22, 0)) if is_instance_valid(halli) else v, 50.0],
		"emanta": [Vector3(0.02, 0.55, 0.24), Vector3(-0.86, 0.405, 0.03), 70.0],
	}


func _kuvakulma() -> Array:
	var n := "kortti"
	match _vaihe:
		"alku":
			n = "alku"
		"peli":
			n = "vaara" if _vaara_t > 0.0 else "sali" if _katsoo_ylos() else "kortti"
		"tarkistus":
			n = "voittaja" if _voittaja != "" else ("kortti" if not _tuotu or _vt < 1.3 + _lukuvali() * _luettavat.size() else "tulossa" if halli._ojennus < 0.0 else "emanta")
		"tulos":
			n = "voittaja" if _voittaja != "" else "emanta"
		"vaihto":  # emännästä salin eteen ja siitä lippuun: suoraan kääntyessä kamera pyyhkäisisi oman olkapään läpi
			n = "alku" if _vt < 0.75 else "kortti"
		"loppu":
			n = "alku"
	_rajaus = n
	return _rajaukset()[n]


# --- Kädet ------------------------------------------------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	var h := HUUDOT.duplicate()
	if _vihje.size() == 4:
		var missa: String = ["vasemmalla", "keskellä", "oikealla"][_vihje[0]]
		var n := Arvonta.nimi(_vihje[2])
		h["vihje"] = [["martta", "%s! Sulla on se %s." % [n, missa]], ["martta", "Siinä %s, leimaa toki. Tuossa %s." % [n, missa]]]
	elif _vihje.size() == 1:
		h["yksi"] = [[(_vihje[0] as String).to_lower(), "Yksi enää! Yksi!"], [(_vihje[0] as String).to_lower(), "Nyt ei uskalla hengittää. Yks puuttuu."]]
	if _voittaja != "":
		h["voittaja"] = [[_voittaja.to_lower(), "BINGO!"]]
	return h


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	if not _huudot().has(laji):
		return
	huutelijat = [{"nimi": "Bingoemäntä", "paikka": _suu(halli.emanta), "mista": ""}]
	for n: String in halli.pelaajat:
		huutelijat.append({"nimi": n, "paikka": _suu(halli.pelaajat[n]), "mista": ""})
	super(laji, tod, tarkea, vain_isanta)


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "lepo"


## "lepo" ja "veto": kämmen alaspäin, käden luu kehyksen origossa. "tussi": pinsettiote rungosta.
func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if malli == "tussi":
		var t := super(malli, kierto, kaanto, kallistus, kyynar, lr)
		t.rots = Ote.osittain(_omat.hahmo, t.rots, 1.0, 0.85)  # peukalo nivelrajoihin
		return t
	var o: Array = OTTEET.lepo
	if malli == "veto" and kyynar == Vector3.ZERO:
		kyynar = veto.kyynar
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var y := -(g.n as Vector3)
	var z := -(g.f as Vector3)
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, lepokasi.sormet, lepokasi.peukalo), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(y.cross(z).normalized(), y, z).transposed(), Vector3.ZERO)}


## Tussi kädessä: kärki kohteen yllä, painettaessa paperissa. Origo kärjessä, +Y runkoa pitkin.
func _tussi_tf() -> Transform3D:
	var p := _karki()
	var ylos := 0.020
	if _vaihe == "tarkistus" and _voittaja == "" and _rajaus == "kortti":
		# Rivi luetaan tussin kärjellä: kärki käy joka numerolla
		var i: int = _luettavat[mini(_luettu, _luettavat.size() - 1)]
		p = Lippu.piste(_kortti, i / 5, i % 5) + Vector3(0, 0, 0.007)
		ylos = 0.006 + 0.012 * (1.0 - absf(fposmod((_vt - 1.1) / _lukuvali(), 1.0) - 0.5) * 2.0)
	elif _vaihe != "peli":
		p = Vector3(0.265, 0, 0.055)
		ylos = 0.024
	if _leimaus >= 0.0:
		p = _leimakohta
		ylos *= 1.0 - smoothstep(0.0, PAINO[0], _leimaus) * (1.0 - smoothstep(PAINO[1], PAINO[2], _leimaus))
	p.y = 0.0016 + ylos
	if _tussi_p == Vector3.INF:
		_tussi_p = p
	# Käsi seuraa kohdetta pehmeästi; painettaessa suoraan
	_tussi_p = p if _leimaus >= 0.0 and _leimaus < PAINO[1] else _tussi_p.lerp(p, 1.0 - exp(-24.0 * get_process_delta_time()) if not bot else 0.33)
	return tussi_kehys(_tussi_p)


var _tussi_p := Vector3.INF


func tussi_kehys(p: Vector3) -> Transform3D:
	var y := tussi_akseli.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	# Käsi kääntyy kohteen mukaan kuin kyynärvarsi: vasemmalla sormet osoittavat vasemmalle
	return Transform3D(Basis(Vector3.UP, -p.x * tussi_seuraa) * Basis(y, tussi_kierto) * Basis(x, y, x.cross(y)), p)


func _kaden_kohde() -> Array:
	return ["tussi", "tussi", _tussi.transform, 0.3]


func vetokehys(u: float) -> Transform3D:
	return lepokehys((veto.a as Vector3).lerp(veto.b, u), lerpf(veto.ka, veto.kb, u), veto.nokka)


func lepokehys(p: Vector3, kaanto: float, nokka: float = lepokasi.nokka) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, nokka) * Basis(Vector3.BACK, lepokasi.kallistus), p + Vector3(0, lepokasi.korkeus, 0))


func _vasemman_kohde() -> Array:
	if _rajaus in ["tulossa", "emanta"]:  # tilaa palkinnoille
		return []
	var x := Vector3(lepokasi.x, 0, lepokasi.z)
	if _vaihe == "vaihto":
		var u := smoothstep(VAIHTO[0], VAIHTO[1], _vt)
		if _vt < 0.6:
			return ["pois", "lepo", _piilokasi("_l"), 0.3]
		return ["vaihto", "veto", vetokehys(u), VAIHTO[0] - 0.7]
	return ["lepo", "lepo", lepokehys(x, lepokasi.kaanto), 0.4]


## Käsi tulee pöydän reunan yli kameran vierestä, ei pöydän läpi.
func _piilokasi(lr := "_r") -> Transform3D:
	if lr == "_l":  # vasen väistyy pöydän reunan ylle, kun emäntä tuo palkinnon
		return lepokehys(Vector3(-0.36, 0.09, 0.32), -0.3)
	var s := 1.0
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3(eye.x + 0.32 * s, 0.10, 0.50))


# --- Käyttöliittymä ja äänet -----------------------------------------------------------------------------------------------------------------------------

func _tilanne() -> String:
	return "Kierros %d: %s. Palkinto: %s" % [a.kierros + 1, (_sarja().nimi as String).to_lower(), _sarja().palkinto] if _vaihe in ["alku", "peli"] else ""


func _peli_kesken() -> bool:
	return not _vaihe in ["alku", "tulos"]


func _ohjeteksti() -> String:
	match _vaihe:
		"alku":
			return "%s aloita kierros   %s lähde" % [Settings.cap("interact"), Lopetus.cap()]
		"peli":
			return "[Hiiri] tai %s %s tussi   %s leimaa   %s katso taulua   %s huuda BINGO   %s lähde" % [Settings.pair("left", "right"), Settings.pair("forward", "back"),
				Settings.cap("interact"), Settings.cap("bell"), Settings.cap("jump"), Lopetus.cap()]
		"tulos":
			return "%s %s" % [Settings.cap("interact"), "illan tulos" if a.kierros + 1 >= Arvonta.ROUNDS.size() else "seuraava kierros"]
		"loppu":
			return "%s takaisin kadulle" % Settings.cap("interact")
	return ""


func _hud_esteet(s: Vector2) -> Array:
	var l := [Rect2(16, 56, 236, 138)] if _vaihe == "peli" else []
	if _rajaus == "kortti":
		if _vaihe == "peli":
			l.append(Rect2(s.x - 172, 56, 156, 156))
		var p := _ruudulla(Lippu.metreina(Vector2.ZERO))
		l.append(Rect2(p, Vector2.ZERO).expand(_ruudulla(Lippu.metreina(Lippu.KOKO))).expand(_ruudulla(Lippu.metreina(Vector2(Lippu.KOKO.x, 0)))).expand(
			_ruudulla(Lippu.metreina(Vector2(0, Lippu.KOKO.y)))))
	elif _rajaus == "sali":
		l.append(Rect2(s.x * 0.38, s.y * 0.05, s.x * 0.62, s.y * 0.45))
	else:
		l.append(Rect2(s.x * 0.36, s.y * 0.32, s.x * 0.28, s.y * 0.3))
	return l


## Numeropallo: kirjain ylhäällä, numero keskellä.
func _pallo(ci: Control, c: Vector2, r: float, num: int, al := 1.0) -> void:
	var v: Color = VARI[(num - 1) / 15]
	ci.draw_circle(c + Vector2(2, 4), r, Color(0, 0, 0, 0.35 * al), true, -1.0, true)
	ci.draw_circle(c, r, Color(v, al), true, -1.0, true)
	ci.draw_circle(c - Vector2(r * 0.30, r * 0.36), r * 0.36, Color(1, 1, 1, 0.22 * al), true, -1.0, true)
	ci.draw_circle(c, r * 0.70, Color(0.985, 0.98, 0.95, al), true, -1.0, true)
	var b := Kyltit.fontti("lihava")
	var k1 := int(r * 0.42)
	var k2 := int(r * 0.74)
	ci.draw_string(b, c + Vector2(-r, -r * 0.24), Arvonta.LETTERS[(num - 1) / 15], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, k1, Color(v.darkened(0.25), al))
	ci.draw_string(b, c + Vector2(-r, r * 0.44), str(num), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, k2, Color(0.08, 0.07, 0.09, al))


func _piirra_peli(ci: Control, s: Vector2, f: Font, vaalea: Color, _esteet: Array) -> void:
	if _vaihe != "peli":
		return
	# Viimeisin numero ja kaksi edellistä; vanhemmat näkee vain taulusta
	MG.box(ci, Rect2(16, 56, 236, 138), Color(0.08, 0.07, 0.06, 0.78), 12)
	if a.n > 0:
		var u := smoothstep(0.0, 0.22, _pallo_t)
		var num: int = a.jarjestys[a.n - 1]
		_pallo(ci, Vector2(76, 116), 46.0 * lerpf(0.6, 1.0, u) * (1.0 + 0.10 * sin(PI * clampf(_pallo_t / 0.4, 0.0, 1.0))), num, u)
		for i in mini(2, a.n - 1):
			_pallo(ci, Vector2(158 + i * 56, 104), 24.0, a.jarjestys[a.n - 2 - i], 0.9 - 0.3 * i)
		ci.draw_string(f, Vector2(134, 160), "Huudettu %d" % a.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, vaalea)
		var lempi: String = KUTSUT.get(num, "")
		ci.draw_string(f, Vector2(24, 185), "\"%s\"" % lempi if lempi != "" else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.45))
	else:
		ci.draw_string(f, Vector2(16, 132), "Ensimmäinen numero...", HORIZONTAL_ALIGNMENT_CENTER, 236, 18, vaalea)
	# Kierroksen kuvio (katse ylhäällä numerotaulu on sen paikalla)
	if _rajaus != "kortti":
		return
	var k := Rect2(s.x - 172, 56, 156, 156)
	MG.box(ci, k, Color(0.08, 0.07, 0.06, 0.78), 12)
	ci.draw_string(f, k.position + Vector2(0, 24), "1 rivi" if a.kierros == 0 else "2 riviä", HORIZONTAL_ALIGNMENT_CENTER, k.size.x, 18, Color(1.0, 0.85, 0.35))
	var malli: Array = [[[10, 11, 12, 13, 14]], [[2, 7, 12, 17, 22]], [[0, 6, 12, 18, 24]]][int(_t / 1.6) % 3] if a.kierros == 0 \
		else [[[0, 1, 2, 3, 4], [15, 16, 17, 18, 19]], [[5, 6, 7, 8, 9], [3, 8, 13, 18, 23]], [[1, 6, 11, 16, 21], [4, 8, 12, 16, 20]]][int(_t / 1.6) % 3]
	for i in 25:
		var q := Rect2(k.position + Vector2(25 + (i % 5) * 21.5, 36 + (i / 5) * 21.5), Vector2(19, 19))
		ci.draw_rect(q, Color(0.93, 0.91, 0.85))
		if malli.any(func(r: Array) -> bool: return i in r):
			ci.draw_circle(q.get_center(), 8.0, Color(0.88, 0.10, 0.24), true, -1.0, true)
	# Tussin alla oleva ruutu
	if _rajaus == "kortti":
		var o: Array = Lippu.osuma(_karki(), 14.0)
		if not o.is_empty():
			var r := Lippu.ruutu(o[0], o[1], o[2])
			var pts := PackedVector2Array()
			for c: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), r.position]:
				pts.append(_ruudulla(Lippu.metreina(c) + Vector3(0, 0.0016, 0)))
			ci.draw_polyline(pts, Color(1, 1, 1, 0.55), 6.0, true)
			ci.draw_polyline(pts, Color(0.88, 0.10, 0.24, 0.95), 3.0, true)


func _aanitaulu() -> Dictionary:
	return {
		"leima": [[[150.0, 0.55, 55.0], [92.0, 0.6, 42.0], [310.0, 0.18, 90.0]], 0.42, 85.0, 0.16],
		"pallo": [[[1850.0, 0.35, 120.0], [2900.0, 0.2, 160.0], [980.0, 0.2, 110.0]], 0.15, 300.0, 0.06],
		"numero": [[[659.0, 0.30, 5.0], [523.0, 0.28, 3.6], [1318.0, 0.08, 9.0], [1046.0, 0.07, 7.0]], 0.0, 100.0, 0.75],
		"poyta": [[[110.0, 0.7, 26.0], [205.0, 0.35, 34.0], [420.0, 0.12, 60.0]], 0.35, 60.0, 0.3],
		"naputus": [[[240.0, 0.4, 70.0], [130.0, 0.4, 55.0]], 0.2, 160.0, 0.1],
	}
