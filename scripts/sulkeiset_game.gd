extends Node3D
## Sulkeisharjoitus KASARMI 1:n takakentällä (kertausharjoitus, main.gd _start_sulkeiset). Pelataan pelimaailmassa (CLAUDE.md
## malli 1): solmu lisätään sulkeiskentän juureen (retki_varuskunta.gd sulkeis_root: +X rivin suunta, +Z kouluttajaan päin),
## joten kenttä, kasarmi ja valo tulevat pelistä. Kahdeksan reserviläisen rivi (pelaaja kuudes vasemmalta) M/62-tyylisissä
## maastopuvuissa ja lakeissa, kersantti rivin edessä.
## Komennot Sulkeisjärjestysoppaan (SULKOPAS 2016, Pääesikunta) muodoissa: yksiosaiset ASENTO ja LEPO, kaksiosaiset
## valmistava osa – toimeenpano-osa (KÄÄNNÖS OIKEAAN – PÄIN, KÄÄNNÖS VASEMPAAN – PÄIN, TÄYSKÄÄNNÖS VASEMPAAN – PÄIN,
## TAHDISSA – MARS, OSASTO – SEIS). Täyskäännös tehdään aina vasemman kautta. Pelaaja painaa toimeenpano-osan jälkeen
## oikeaa näppäintä (asetuksista): toiminto = ASENTO ja SEIS, hyppy = LEPO, oikealle / vasemmalle = käännökset, taakse =
## täyskäännös, eteen = TAHDISSA MARS. Valmistavan osan aikana painettu = ennakointi (virhe), väärä = virhe, yli 1,3 s =
## myöhässä. Joskus toimeenpano-osaa ei tule (ansa). Muut tekevät liikkeen pienellä viiveellä; Pelkonen erehtyy välillä.
## Arvosana oikeiden osuudesta (läpi vähintään 70 %).
## Asennot ja liikkeet tulevat oppaan mukaan moduulista sulkeis.gd (docs/sulkeisjarjestys.md): asento, lepo, käännökset
## kantapäällä kahdessa vaiheessa, tahtimarssi lähtöaskelineen ja pysähdys. Rivi on pituusjärjestyksessä (pisin rivin oikealla
## sivustalla), kersantti seisoo asennossa. SEIS-käskyn toimeenpano-osa annetaan oikean jalan osuessa maahan; koko osasto
## lähtee ja pysähtyy pelaajan tahdissa (rivi pysyy koossa).
## Harjoitusohjelmia on viisi (OHJELMAT), ja main.gd valitsee niistä seuraavan aina, kun edellinen on suoritettu: perusliikkeet;
## ojennus, lakkiotteet, rukousasento ja luutnantin tervehtiminen; aseotteet (sulkeis_ase.gd); kaarto ja tahtijuoksu;
## muodonmuutokset, poistuminen ja järjestyminen (sulkeis_osasto.gd). Näppäimet riippuvat ohjelmasta (_hint_text). Koko
## osaston liikkeet (marssi, kaarto, muodot) alkavat pelaajan vastauksesta, jotta osasto pysyy koossa.
## finished(r): {"quit", "pass", "grade", "oikein", "komentoja", "ohjelma"}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const Osasto := preload("res://scripts/sulkeis_osasto.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const N := 8
const ME := 5  # pelaajan paikka rivissä (0 = vasen reuna kouluttajasta katsoen oikealla)
const DX := Osasto.VALI  # rivin väli: ojennuksessa nyrkki yltää naapurin olkapäälle
const KERSANTTI := Vector3(0, 0, 4.6)
const STEP := 0.66  # marssin askel (m), koko osastolla sama
const TAHTI := Sulkeis.TAHTI  # askelta sekunnissa (n. 117 / min)
const PYSAHDYS := 0.95  # matka SEIS-käskyn toimeenpano-osasta pysähdykseen (m): askel vasemmalla ja oikea viereen
## Rivin pituudet oikealta sivustalta (indeksi 0) vasemmalle: rivi järjestyy pituusjärjestykseen. Pelaaja (ME) 1,80.
const PITUUDET := [1.88, 1.86, 1.85, 1.83, 1.82, 1.80, 1.77, 1.74]
const IKKUNA := 1.3  # vastausaika toimeenpano-osasta (s)
const PELKONEN := 2
## Komennot: valmistava osa, toimeenpano-osa, näppäin, liike. Liike: "asento", "lepo", "oik", "vas", "taakse", "mars", "seis".
const KOMENNOT := {
	"asento": ["", "ASENTO!", "interact", "asento"],
	"lepo": ["", "LEPO!", "jump", "lepo"],
	"oik": ["KÄÄNNÖS OIKEAAN –", "PÄIN!", "right", "oik"],
	"vas": ["KÄÄNNÖS VASEMPAAN –", "PÄIN!", "left", "vas"],
	"taakse": ["TÄYSKÄÄNNÖS VASEMPAAN –", "PÄIN!", "back", "taakse"],
	"mars": ["TAHDISSA –", "MARS!", "forward", "mars"],
	"seis": ["OSASTO –", "SEIS!", "interact", "seis"],
	"ojennus": ["", "OJENNUS!", "right", "ojennus"],
	"katse_eteen": ["KATSE ETEEN –", "PÄIN!", "forward", "katse_eteen"],
	"katse_oik": ["HUOMIO, KATSE OIKEAAN –", "PÄIN!", "right", "katse_oik"],
	"lakki_pois": ["LAKKI –", "PÄÄSTÄ!", "back", "lakki_pois"],
	"lakki_paahan": ["LAKKI –", "PÄÄHÄN!", "back", "lakki_paahan"],
	"rukous": ["", "RUKOILKAAMME!", "left", "rukous"],
	"aamen": ["", "AAMEN!", "left", "aamen"],
	"eteen": ["ETEEN –", "VIE!", "forward", "eteen"],
	"olalle": ["OLALLE –", "VIE!", "right", "olalle"],
	"selkaan": ["SELKÄÄN –", "VIE!", "back", "selkaan"],
	"v_eteen": ["VAIHEITTAIN ETEEN –", "YKS!", "forward", "v_eteen"],
	"v_olalle": ["VAIHEITTAIN OLALLE –", "YKS!", "right", "v_olalle"],
	"kaks": ["", "KAKS!", "left", "kaks"],
	"kaarto_o": ["KAARTO OIKEAAN –", "MARS!", "right", "kaarto_o"],
	"kaarto_v": ["KAARTO VASEMPAAN –", "MARS!", "left", "kaarto_v"],
	"eteenpain": ["ETEEN –", "PÄIN!", "forward", "eteenpain"],
	"juoksuun": ["JUOKSUUN –", "MARS!", "forward", "juoksuun"],
	"kayntiin": ["KÄYNTIIN –", "MARS!", "back", "kayntiin"],
	"nelja": ["NELJÄ ASKELTA –", "MARS!", "forward", "nelja"],
	"paririviin": ["PARIRIVIIN –", "MARS!", "forward", "paririvi"],
	"riviin": ["RIVIIN –", "MARS!", "forward", "rivi"],
	"parijonoon": ["PARIJONOON –", "MARS!", "forward", "parijono"],
	"jonoon": ["JONOON –", "MARS!", "forward", "jono"],
	"poistu": ["TAAKSE –", "POISTU!", "back", "poistu"],
	"jarjesty": ["RIVIIN –", "JÄRJESTY!", "forward", "jarjesty"],
}
## Koko osaston yhteiset liikkeet: alkavat, kun pelaaja vastaa.
const YHTEISET := ["mars", "seis", "kaarto_o", "kaarto_v", "eteenpain", "juoksuun", "kayntiin", "nelja", "paririvi", "rivi", "parijono", "jono",
	"poistu", "jarjesty"]
## Harjoituksen kulku (ansat "!..." : valmistava osa ilman toimeenpanoa). Rivi palaa lopussa alkuasemiin kasvot kouluttajaan.
const KULKU := ["asento", "oik", "vas", "taakse", "!vas", "taakse", "lepo", "asento", "vas", "mars", "seis", "taakse", "mars", "seis",
	"!oik", "vas", "oik", "oik", "taakse", "lepo"]
## Ohjelmat: kulku, alkumuoto ja suuntamiehen paikka, kersantin paikka, alkupuhe ja ehdot (komennon järjestysnumero ->
## [akseli, suunta, raja]: valmistava osa annetaan vasta, kun osaston kärki on ohittanut rajan kentällä).
const OHJELMAT := [
	{"nimi": "Perusliikkeet", "kulku": KULKU, "muoto": "rivi", "alku": Vector3(-3.5 * DX, 0, 0), "kersantti": KERSANTTI, "ehdot": {},
		"puhe": "Ryhmä, kuulkaa! Sulkeiset. Komento valmistavalla osalla, liike vasta toimeenpano-osasta. Ei ennakoida!"},
	{"nimi": "Ojennus ja lakki", "kulku": ["asento", "ojennus", "katse_eteen", "lepo", "asento", "lakki_pois", "rukous", "aamen", "asento", "!lakki_paahan",
		"lakki_paahan", "katse_oik", "katse_eteen", "ojennus", "katse_eteen", "lepo"], "muoto": "rivi", "alku": Vector3(-3.5 * DX, 0, 0),
		"kersantti": KERSANTTI, "ehdot": {}, "puhe": "Tänään ojennus ja lakkiotteet. Rivi suoraksi kuin viivoitin, ja lakki päästä vasta käskystä!"},
	{"nimi": "Aseotteet", "kulku": ["asento", "v_eteen", "kaks", "v_olalle", "kaks", "eteen", "olalle", "!eteen", "lepo", "asento", "selkaan", "lepo", "asento", "olalle",
		"!selkaan", "eteen", "olalle", "lepo"], "muoto": "rivi", "alku": Vector3(-3.5 * DX, 0, 0), "kersantti": KERSANTTI, "ehdot": {}, "ase": true,
		"puhe": "Aseotteet! Vain kädet liikkuvat, vartalo ja pää eivät. Ensin vaiheittain: YKS – KAKS."},
	{"nimi": "Kaarto ja tahtijuoksu", "kulku": ["asento", "oik", "juoksuun", "kayntiin", "seis", "taakse", "mars", "kaarto_o", "eteenpain", "kaarto_o",
		"eteenpain", "seis", "oik", "lepo"], "muoto": "paririvi", "alku": Vector3(7.0, 0, -2.4), "kersantti": Vector3(-4.6, 0, 2.6),
		"ehdot": {3: ["x", -1.0, 1.5], 4: ["x", -1.0, -4.5], 7: ["x", 1.0, -4.6], 9: ["z", 1.0, 3.2], 11: ["x", -1.0, -3.0]},
		"puhe": "Paririvistä parijonoon, juosten ja kaartaen. Kaarteessa sisämies lyhentää askelta, ulkomies ei!"},
	{"nimi": "Muodonmuutokset", "kulku": ["asento", "paririviin", "riviin", "paririviin", "oik", "jonoon", "parijonoon", "mars", "jonoon", "seis", "vas", "lepo", "asento",
		"poistu", "asento", "jarjesty", "lepo"], "muoto": "rivi", "alku": Vector3(4.5, 0, 4.4), "kersantti": Vector3(1.0, 0, 8.8),
		"ehdot": {}, "puhe": "Muodonmuutokset! Ensimmäinen puoliryhmä pysyy, toinen marssii paikalleen. Suuntamies on pisin, oikealla."},
]
const NIMET := ["Huotari", "Pasanen", "Pelkonen", "Korhonen", "Kemppainen", "sinä", "Heikkinen", "Moilanen"]

var drunk := 0.0
var auto := false  # testi: syöte press()-kutsuilla
var rng := RandomNumberGenerator.new()
var ohjelma := 0  # OHJELMAT-indeksi (main.gd: suoritettujen harjoitusten mukaan)

var phase := "alku"  # alku | valmistava | odotus | toimeenpano | liike | loppu
var komento_i := -1
var oikein := 0
var komentoja := 0
var virheet: Array = []  # [komennon nimi, syy]
var _people: Array = []  # rivin hahmot
var _sul: Array = []  # Sulkeis per rivin hahmo
var _pend: Array = []  # odottavat liikkeet per hahmo (edellinen käännös tai pysähdys kesken)
var _sul_k: RefCounted  # kersantin Sulkeis
var _os: RefCounted  # osasto (sulkeis_osasto.gd)
var _kulku: Array = []
var _ohj := {}
var _luutnantti: Node3D  # tervehdittävä (ojennusohjelma)
var _kupla_siirto := {}  # puhuja -> kuplan siirto (px), _kupla_vaisto
var _sul_l: RefCounted
var _l_lahti := false  # luutnantti on lähtenyt
var _seuraa := false  # rivi seuraa luutnanttia katseellaan
var _kuoro := ""  # koko rivin vastaus
var _kuoro_t := 0.0
var _yaw: Array = []  # tavoitesuunta (rad) per hahmo
var _state: Array = []  # "lepo" / "asento" / "mars"
var _kersantti: Node3D
var pelkonen_vaarin := 0.2  # todennäköisyys, että Pelkonen kääntyy ensin väärään suuntaan
var _cam: Camera3D
var _cam_kohde := Vector3.INF  # tasattu katselupiste ja etäisyys: rajaus lasketaan joka ruutu, mutta kamera liukuu siihen
var _cam_d := 0.0
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _ui: Control
var _keys: Control
var _t := 0.0
var _seq: Array = []
var _say := ""
var _say_t := 0.0
var _note := ""
var _note_t := 0.0
var _current := ""
var _trap := false
var _exe_t := -1.0  # toimeenpano-osan hetki
var _answered := false
var _ended := false
var _march := false
var _marsseja := 0
var _matka_ed := 0.0  # edellisen marssin matka (m): paluumatkalla SEIS ajoitetaan niin, että rivi palaa paikalleen
var _seis_kasky := false  # SEIS-käskyn toimeenpano-osa odottaa oikean jalan osumista maahan
var _oikea_ed := 0
var _shake := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE


func _ready() -> void:
	if rng.seed == 0:
		rng.randomize()
	_ohj = OHJELMAT[posmod(ohjelma, OHJELMAT.size())]
	_kulku = _ohj.kulku
	for i in N:
		var base := {"skin": Color(1.0, 0.86, 0.76).lerp(Color(0.9, 0.72, 0.6), float(i % 3) / 2.0), "hair": "Hair_Buzzed",
			"hair_color": [Color(0.45, 0.35, 0.22), Color(0.15, 0.12, 0.1), Color(0.8, 0.65, 0.4)][i % 3], "height": PITUUDET[i],
			"belly": float((i * 3) % 4) * 0.2}
		if i == ME:
			base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
				"sag": 1.0}
			base.merge(Looks.PLAYER_PARTA, true)
		var ch := Looks.make(self, Sotilas.look(base))
		Sotilas.dress(ch, false, false)
		var lakki := Sotilas.cap(ch)
		_people.append(ch)
		_yaw.append(PI)
		_state.append("lepo")
		_pend.append([])
		var su := Sulkeis.new(ch, {"aani": i == ME, "askel": STEP})
		su.lakki = lakki
		_sul.append(su)
	_os = Osasto.new(_sul, {"askel": STEP})
	_os.aseta(String(_ohj.muoto), _ohj.alku, PI)  # kasvot +Z (kouluttajaan)
	for su: RefCounted in _sul:
		if _ohj.has("ase"):
			su.asento(true)
			su.ota_ase("olalla")
		su.lepo(true)
	_kersantti = Looks.make(self, Sotilas.look({"kuka": "kersantti", "skin": Color(0.92, 0.75, 0.64), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15),
		"height": 1.84, "belly": 0.2}))
	Sotilas.dress(_kersantti, false, false)
	Looks.add_beret(_kersantti, Color(0.2, 0.31, 0.16))
	_kersantti.position = _ohj.kersantti
	_kersantti.rotation.y = _yaw_kohti(_kersantti.position, _os.keskipaikka())  # kasvot riviin
	_sul_k = Sulkeis.new(_kersantti)
	_sul_k.asento(true)  # komentaja antaa käskyt asennossa
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 48.0
	_cam.far = 800.0
	add_child(_cam)
	_cam.current = true
	_build_hud()
	_kersantti_say(String(_ohj.puhe), 4.5)
	_after(4.8, _next)


static func _x(i: int) -> float:
	return (i - (N - 1) * 0.5) * DX


static func _yaw_kohti(mista: Vector3, minne: Vector3) -> float:
	return atan2(-(minne.x - mista.x), -(minne.z - mista.z))


## Saako seuraavan komennon antaa: paikalla tehtävä vasta, kun kaikki ovat valmiit, liikkeessä annettava vasta, kun osasto on
## suorassa ja (ohjelman ehto) kärki on oikeassa kohdassa kenttää.
func _vuoro(i: int) -> bool:
	if _sul_l != null and _seuraa and _sul_l.liikkeessa():
		return false
	if not _os.liikkeella():
		if not _os.levossa() or _os._ele_kesken() or _os.ase_kesken():
			return false
		for q: Array in _pend:
			if not q.is_empty():
				return false
		if _sul_l != null and not _l_lahti and _sul_l.liikkeessa():
			return false
		return not _sul_k.liikkeessa()
	var id := String(_kulku[i]).trim_prefix("!")
	if _os.vaihtuu():
		return false
	if id == "eteenpain":
		return _os.puolin_askelin()
	if id in ["seis", "kaarto_o", "kaarto_v", "jonoon", "parijonoon"] and (not _os.suorassa() or _os.puolin_askelin()):
		return false
	if id == "kayntiin" and _sul[ME].tila != "juoksu":
		return false
	if id == "seis" and _sul[ME].tila == "juoksu":
		return false
	var ehdot: Dictionary = _ohj.ehdot
	if ehdot.has(i):
		var e: Array = ehdot[i]
		var p: Vector3 = _os.karjen_paikka()
		return (p.x if String(e[0]) == "x" else p.z) * float(e[1]) >= float(e[2]) * float(e[1])
	return true


func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


func _kersantti_say(t: String, secs := 2.5) -> void:
	_say = t
	_say_t = secs
	Ilmeet.repliikki(_kersantti, t)


func _narrate(t: String, secs := 3.0) -> void:
	_note = t
	_note_t = secs


# --- Kulku ----------------------------------------------------------------------------------------------------------

func _next() -> void:
	if _ended:
		return
	if komento_i + 1 >= _kulku.size():
		if not _os.levossa():
			_after(0.2, _next)
			return
		komento_i += 1
		_loppu()
		return
	if not _vuoro(komento_i + 1):
		phase = "odota"
		_after(0.1, _next)
		return
	komento_i += 1
	var id: String = _kulku[komento_i]
	_trap = id.begins_with("!")
	_current = id.trim_prefix("!")
	var k: Array = KOMENNOT[_current]
	_answered = false
	_exe_t = -1.0
	if k[0] == "":
		_execute()
		return
	phase = "valmistava"
	var wait := rng.randf_range(0.9, 1.8)
	if _current == "seis" and _march:
		wait = rng.randf_range(0.9, 1.4)
		if _marsseja % 2 == 0 and _matka_ed > 0.0 and posmod(ohjelma, OHJELMAT.size()) == 0:
			# Paluumatka: toimeenpano-osa niin, että rivi pysähtyy lähtöpaikalleen.
			wait = clampf((_matka_ed - PYSAHDYS - float(_sul[ME].matka)) / (STEP * TAHTI) - 0.25, 0.9, 3.2)
	if _os.liikkeella() and _current != "seis":
		wait = rng.randf_range(0.9, 1.2)  # liikkeessä komento annetaan ripeästi: kenttä loppuu
	_kersantti_say(k[0], maxf(2.0, wait + 0.8))
	_after(wait, func() -> void:
		if _ended:
			return
		if _trap:
			phase = "odotus"
			_after(1.6, func() -> void:
				if _ended or phase != "odotus":
					return
				_kersantti_say("...ei mitään! Hyvä. Kukaan ei liikahtanut?", 2.2)
				if not _answered:
					komentoja += 1
					oikein += 1
					_feedback(true, "Ansa: pysyit paikallasi.")
				_npc_trap_mistake()
				_after(2.0, _next))
		elif _current == "seis" and _march:
			_seis_kasky = true  # toimeenpano-osa, kun oikea jalka osuu maahan (_process)
		else:
			_execute())


func _execute() -> void:
	var k: Array = KOMENNOT[_current]
	_kersantti_say(("%s %s" % [k[0], k[1]]).strip_edges(), 1.6)
	Sfx.play("whoosh", -14.0, 0.7)
	phase = "toimeenpano"
	_exe_t = _t
	komentoja += 1
	if _current in ["oik", "vas", "taakse"]:
		_os.kaannetty(_current)
	if _os.levossa() and _current != "jarjesty":
		_os.paivita_kehys()
	_komento_annettu()
	for i in N:
		if i == ME or String(k[3]) in YHTEISET:
			continue
		var wrong := i == PELKONEN and rng.randf() < pelkonen_vaarin and _current in ["oik", "vas"]
		_npc_move(i, rng.randf_range(0.12, 0.42), wrong)
	_after(IKKUNA, func() -> void:
		if phase == "toimeenpano" and not _answered:
			_answered = true
			virheet.append([_current, "myöhässä"])
			_feedback(false, "Myöhässä!")
			_kersantti_say("Herätys, reserviläinen! Muut tekivät jo." if not String(k[3]) in YHTEISET else "Herätys, reserviläinen! Koko osasto odottaa.", 2.2)
			_do(ME, String(k[3]))
			_after(1.8, _next))


## Pelaajan näppäin (Input tai testi). Valmistavan osan aikana mikä tahansa komentonäppäin = ennakointi.
func press(action: String) -> void:
	if _ended or _answered:
		return
	match phase:
		"valmistava", "odotus":
			_answered = true
			komentoja += 1
			virheet.append([_current, "ennakointi"])
			_feedback(false, "Ennakointi!")
			_shake = 0.5
			_kersantti_say("KUKA LIIKAHTI?! Valmistava osa on valmistava osa! Uudestaan.", 2.6)
			_seq.clear()
			_seis_kasky = false
			_after(2.8, func() -> void:
				komento_i -= 1
				_next())
			# ennakoitu liike näkyy: hahmo nytkähtää (seistessä; marssissa ei)
			_sul[ME].nytkahda()
		"toimeenpano":
			_answered = true
			var k: Array = KOMENNOT[_current]
			var dt := _t - _exe_t
			if action == String(k[2]):
				oikein += 1
				_feedback(true, "Oikein (%.2f s)" % dt)
				_do(ME, String(k[3]))
			else:
				virheet.append([_current, "väärä liike"])
				_feedback(false, "Väärä liike!")
				_shake = 0.4
				# Väärä liike näkyy seistessä; marssissa ja väärän marssiinlähdön kohdalla hahmo vain nytkähtää.
				var mv := _action_move(action) if not _march else ""
				if not mv in ["oik", "vas", "taakse", "lepo"] or not String(k[3]) in ["oik", "vas", "taakse", "asento", "lepo"]:
					mv = ""
					if not _march:
						_sul[ME].nytkahda()
				if mv != "":
					_do(ME, mv)
				_kersantti_say("Toinen %s! Korjaa!" % ("oikea" if _current == "oik" else "vasen" if _current == "vas" else "kerta") if _current in ["oik", "vas"] or
					String(k[3]) in ["asento", "lepo", "taakse"] else "Väärin! Kuuntele komento loppuun!", 2.0)
				_after(1.0, func() -> void:
					if mv != "":
						_undo_wrong(mv)
					_do(ME, String(k[3]))
					if mv in ["oik", "vas", "taakse"]:
						_do(ME, "paikalle"))
			_after(maxf(1.4, IKKUNA - dt + 0.6), _next)


func _action_move(action: String) -> String:
	for key: String in ["asento", "lepo", "oik", "vas", "taakse"]:
		if String(KOMENNOT[key][2]) == action and key in _kulku:
			return String(KOMENNOT[key][3])
	return ""


## Väärä käännös takaisin (ennen oikeaa liikettä).
func _undo_wrong(mv: String) -> void:
	match mv:
		"oik":
			_do(ME, "vas")
		"vas":
			_do(ME, "oik")
		"taakse":
			_do(ME, "taakse")


func _npc_move(i: int, delay: float, wrong: bool) -> void:
	var mv := String(KOMENNOT[_current][3])
	_after(delay, func() -> void:
		if _ended:
			return
		if wrong:
			_do(i, "vas" if mv == "oik" else "oik")
			_after(0.7, func() -> void:
				if _ended:
					return
				_kersantti_say("PELKONEN! Toinen %s!" % ("oikea" if mv == "oik" else "vasen"), 1.8)
				_do(i, "taakse")  # väärästä suunnasta oikeaan: täyskäännös
				_do(i, "paikalle"))
		else:
			_do(i, mv))


## Ansakomennossa Pelkonen joskus lähtee liikkeelle ja palaa nolona.
func _npc_trap_mistake() -> void:
	if rng.randf() < 0.5 and not _os.liikkeella():
		_sul[PELKONEN].nytkahda()


## Liike hahmolle i. Liikkeet tehdään järjestyksessä: uusi alkaa vasta, kun edellinen käännös tai pysähdys on valmis.
func _do(i: int, mv: String) -> void:
	match mv:
		"oik":
			_yaw[i] = wrapf(float(_yaw[i]) - PI * 0.5, -PI, PI)
		"vas":
			_yaw[i] = wrapf(float(_yaw[i]) + PI * 0.5, -PI, PI)
		"taakse":
			_yaw[i] = wrapf(float(_yaw[i]) + PI, -PI, PI)
	(_pend[i] as Array).append(mv)
	_pump(i)


func _pump(i: int) -> void:
	var su: RefCounted = _sul[i]
	var q: Array = _pend[i]
	while not q.is_empty():
		if su.tila in ["kaannos", "seis"] or (su.tila in ["asento", "lepo"] and su.liikkeessa()):
			return
		var mv: String = q.pop_front()
		match mv:
			"asento":
				su.asento()
				_state[i] = "asento"
			"lepo":
				su.lepo()
				_state[i] = "lepo"
			"oik", "vas", "taakse":
				if su.tila == "lepo":  # käännös tehdään asennossa
					q.push_front(mv)
					su.asento()
					_state[i] = "asento"
					return
				su.kaannos({"oik": -PI * 0.5, "vas": PI * 0.5, "taakse": PI}[mv])
			"mars":
				_state[i] = "mars"
				if i == ME:
					_start_march()
			"seis":
				_state[i] = "asento"
				if i == ME:
					_stop_march()
			"paikalle":
				_paikalle(i)
			"ojennus":
				_os.ojennus_yksi(i)
			"katse_eteen":
				su.katse_eteen()
			"katse_oik":
				su.katse(_katse_luutnanttiin(i))
			"lakki_pois":
				su.lakki_paasta()
			"lakki_paahan":
				su.lakki_paahan()
			"rukous":
				su.rukous()
			"aamen":
				su.aamen()
			"eteen", "v_eteen":
				su.ase.eteen(mv == "v_eteen")
			"olalle", "v_olalle":
				su.ase.olalle(mv == "v_olalle")
			"kaks":
				su.ase.jatka()
			"selkaan":
				su.ase.selkaan()
			_:
				if i == ME:
					_yhteinen(mv)


## Väärän käännöksen jälkeen mies on noin 13 cm sivussa (käännökset tehtiin eri kantapäillä): lyhyin askelin omalle paikalle.
func _paikalle(i: int) -> void:
	if i == 0 or _os.liikkeella() or _sul[0].tila != "asento" or _sul[0].liikkeessa():
		return
	_os.paivita_kehys()
	var v: Vector3 = _os.kehys * (_os.paikka(i) as Vector3) - (_people[i] as Node3D).position
	v.y = 0.0
	if v.length() > 0.03 and v.length() < 0.4:
		_sul[i].siirry(v)


## Koko osaston liike pelaajan vastauksesta.
func _yhteinen(mv: String) -> void:
	match mv:
		"kaarto_o":
			_os.kaarto(-1.0)
		"kaarto_v":
			_os.kaarto(1.0)
		"eteenpain":
			_os.eteenpain()
		"juoksuun":
			_march = true
			_os.juoksuun()
		"kayntiin":
			_os.kayntiin()
		"nelja":
			_os.siirry_askelia(4)
		"paririvi", "rivi", "parijono", "jono":
			if _os.liikkeella():
				_os.muutos_liikkeessa(mv)
			else:
				_os.muutos(mv)
		"poistu":
			_os.poistu(10)
		"jarjesty":
			# Suuntamies kolmen askeleen päähän komennon antajan eteen.
			var y := _kersantti.rotation.y
			var p := _kersantti.position + Vector3(-sin(y), 0, -cos(y)) * STEP * 3.0
			p.y = 0.0
			_os.jarjesty("rivi", p, wrapf(y + PI, -PI, PI))


## Komennon hetkellä muualla tapahtuva: luutnantti tulee ja tervehtii, kersantti vie käden lakkiin.
func _komento_annettu() -> void:
	match _current:
		"katse_oik":
			_seuraa = true
			_after(0.5, func() -> void:
				_sul_k.tervehdi()
				_sul_l.tervehdi())
			_after(1.6, func() -> void:
				_luutnantin_puhe("Hyvää päivää, reserviläiset!"))
			_after(3.0, func() -> void:
				_kuoro = "HYVÄÄ PÄIVÄÄ, HERRA LUUTNANTTI!"
				_kuoro_t = 2.2)
			_after(4.6, func() -> void:
				if _sul_l != null:
					_sul_l.kasi_alas())
		"katse_eteen":
			if _seuraa:
				_seuraa = false
				_sul_k.kasi_alas()
				_after(1.2, func() -> void:
					if _sul_l != null:
						_l_lahti = true
						_sul_l.mars_polku(PackedVector3Array([Vector3(5.0, 0, 3.4), Vector3(10.0, 0, 5.0)]), true))
		"lakki_paahan":
			if not _trap and "katse_oik" in _kulku:
				_luutnantti_tulee()


const LUUTNANTTI_AT := Vector3(-4.6, 0, 3.2)  # rivin oikean sivustan edessä


func _luutnantti_tulee() -> void:
	if _luutnantti != null:
		return
	_luutnantti = Looks.make(self, Sotilas.look({"kuka": "luutnantti", "skin": Color(0.96, 0.8, 0.7), "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.82, "belly": 0.1}))
	Sotilas.dress(_luutnantti, false, false)
	_luutnantti.position = Vector3(-10.5, 0, 5.0)
	_luutnantti.rotation.y = _yaw_kohti(_luutnantti.position, LUUTNANTTI_AT)
	_sul_l = Sulkeis.new(_luutnantti)
	_sul_l.lakki = Sotilas.cap(_luutnantti)
	_sul_l.asento(true)
	_sul_l.mars_polku(PackedVector3Array([LUUTNANTTI_AT + Vector3(-1.2, 0, 0.6), LUUTNANTTI_AT]), true)


var _l_say := ""
var _l_say_t := 0.0


func _luutnantin_puhe(t: String) -> void:
	_l_say = t
	Ilmeet.repliikki(_luutnantti, _l_say)
	_l_say_t = 2.4


## Katseen kulma luutnanttiin ("seuraa tätä katseellaan"), enintään 80° sivulle.
func _katse_luutnanttiin(i: int) -> float:
	if _luutnantti == null:
		return -deg_to_rad(60.0)
	var c: Node3D = _people[i]
	return clampf(wrapf(_yaw_kohti(c.position, _luutnantti.position) - c.rotation.y, -PI, PI), -deg_to_rad(80.0), deg_to_rad(80.0))


## Koko osasto lähtee tahtimarssiin samalla hetkellä (lähtöaskel vasemmalla) nykyiseen suuntaansa.
func _start_march() -> void:
	if _march:
		return
	_march = true
	_marsseja += 1
	_matka_ed = float(_sul[ME].matka) if _marsseja > 1 else 0.0
	_os.mars()


## OSASTO – SEIS: vielä askel vasemmalla, oikea viereen ja asento (koko osasto yhtä aikaa).
func _stop_march() -> void:
	_march = false
	_os.seis()


func _feedback(ok: bool, t: String) -> void:
	_flash = 0.6
	_flash_col = Color(0.35, 1.0, 0.45) if ok else Color(1.0, 0.35, 0.3)
	_narrate(t, 1.6)
	if not ok:
		Sfx.palaute("virhe")


func _loppu() -> void:
	phase = "loppu"
	var g := grade()
	_kersantti_say({"Kiitettävä": "Hyvä ryhmä! Noin se menee. Kantapäät kopisi kuin yksi mies.",
		"Hyvä": "Ihan hyvä. Pientä hajontaa, mutta ei hävetä.",
		"Tyydyttävä": "Menettelee. Ensi kerralla vähemmän ennakointia.",
		"Uusinta": "Mitä tämä oli? Tänne uudestaan huomenna."}[g], 5.0)
	Sfx.palaute("onnistuminen" if g != "Uusinta" else "havio")
	print("SULKEISET loppu: oikein %d/%d, arvosana %s, virheet %s" % [oikein, komentoja, g, virheet])
	_after(5.5 if not auto else 0.5, func() -> void: _finish(false))


func osuus() -> float:
	return float(oikein) / maxf(1.0, float(komentoja))


func grade() -> String:
	var o := osuus()
	return "Kiitettävä" if o >= 0.95 else "Hyvä" if o >= 0.85 else "Tyydyttävä" if o >= 0.7 else "Uusinta"


func _finish(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit({"quit": quit, "pass": not quit and osuus() >= 0.7, "grade": grade(), "oikein": oikein, "komentoja": komentoja,
		"ohjelma": String(_ohj.nimi)})
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_say_t -= delta
	_note_t -= delta
	_flash = maxf(0.0, _flash - delta)
	_shake = maxf(0.0, _shake - delta * 2.0)
	if _say_t <= 0.0 and _say != "":
		_say = ""
	# Vain ennen tätä ruutua lisätyt: kutsuttu voi ajastaa itsensä uudelleen (_next 0,1 s), ja pitkällä ruudulla (delta yli
	# 0,1 s) samalla kierroksella käsitelty uusi ajastus jäisi ikuiseen silmukkaan.
	var ajat := _seq.duplicate()
	for e: Array in ajat:
		e[0] -= delta
		if e[0] > 0.0:
			continue
		var paikka := _seq.find(e)
		if paikka < 0:  # aiempi kutsu tyhjensi ajastukset
			continue
		_seq.remove_at(paikka)
		(e[1] as Callable).call()
		if _ended:
			return
	_os.paivita(delta)
	for i in N:
		_pump(i)
	_l_say_t -= delta
	_kuoro_t -= delta
	_kersantti_katsoo(delta)
	_sul_k.paivita(delta)
	if _sul_l != null:
		_sul_l.paivita(delta)
		if not _seuraa and not _sul_l.liikkeessa() and _luutnantti.position.x > 9.0:
			_sul_l.vapauta()
			_luutnantti.queue_free()
			_luutnantti = null
			_sul_l = null
	if _seis_kasky:
		var me: RefCounted = _sul[ME]
		if me.tila != "mars" or int(me.oikea_n) != _oikea_ed:
			_seis_kasky = false
			_execute()
	_oikea_ed = int(_sul[ME].oikea_n)
	if not auto and not _ended:
		_read_input()
	_update_cam(delta)
	_keys.set_text(_hint_text())
	_ui.queue_redraw()


func _read_input() -> void:
	if Input.is_key_pressed(KEY_ESCAPE) or Input.is_action_just_pressed("mount"):
		_finish(true)
		return
	for a in ["interact", "jump", "left", "right", "back", "forward"]:
		if Input.is_action_just_pressed(a):
			press(a)
			return


func _hint_text() -> String:
	var e := Settings.cap("interact")
	var j := Settings.cap("jump")
	var lo := Settings.cap("mount")
	match posmod(ohjelma, OHJELMAT.size()):
		1:
			return "%s asento   %s lepo   %s ojennus / katse oikeaan   %s katse eteen   %s lakki   %s rukous / aamen   %s lopeta" % [e, j, Settings.cap("right"),
				Settings.cap("forward"), Settings.cap("back"), Settings.cap("left"), lo]
		2:
			return "%s asento   %s lepo   %s eteen vie   %s olalle vie   %s selkään vie   %s kaks   %s lopeta" % [e, j, Settings.cap("forward"),
				Settings.cap("right"), Settings.cap("back"), Settings.cap("left"), lo]
		3:
			return "%s asento / seis   %s lepo   %s käännös / kaarto   %s taakse / käyntiin   %s mars / juoksuun / eteenpäin   %s lopeta" % [e, j,
				Settings.pair("left", "right"), Settings.cap("back"), Settings.cap("forward"), lo]
		4:
			return "%s asento / seis   %s lepo   %s käännös   %s mars / järjesty   %s poistu   %s lopeta" % [e, j, Settings.pair("left", "right"),
				Settings.cap("forward"), Settings.cap("back"), lo]
	return "%s asento / seis   %s lepo   %s käännös   %s täyskäännös   %s tahdissa mars   %s lopeta" % [e, j, Settings.pair("left", "right"),
		Settings.cap("back"), Settings.cap("forward"), lo]


## Kersantti pitää rintamasuunnan osastoon: kun se on siirtynyt, hän kääntyy (käännökset kantapäällä) sitä kohti.
func _kersantti_katsoo(_delta: float) -> void:
	if posmod(ohjelma, OHJELMAT.size()) in [0, 1, 2] or _sul_k.tila != "asento" or _sul_k.liikkeessa() or _sul_k.ele_kesken():
		return
	var ero := wrapf(_yaw_kohti(_kersantti.position, _os.keskipaikka()) - _kersantti.rotation.y, -PI, PI)
	if absf(ero) > deg_to_rad(28.0):
		_sul_k.kaannos(ero)


# --- Kamera ---------------------------------------------------------------------------------------------------------

## Kamera kouluttajan takaa viistosti: koko rivi ja kouluttaja kuvassa, rajaus lasketaan projisoimalla (rivin leveys n. 80 %
## ruudusta). Marssiessa seuraa rivin keskikohtaa.
func _update_cam(delta: float) -> void:
	var c := Vector3.ZERO
	for ch: Node3D in _people:
		c += ch.position
	c /= N
	var look := c + Vector3(0, 1.1, 0.8)
	var dir := Vector3(0.35, 0.42, 1.0).normalized()
	var pts: Array = []
	for ch: Node3D in _people:
		pts.append(to_global(ch.position + Vector3(0, 0.0, 0)))
		pts.append(to_global(ch.position + Vector3(0, 1.95, 0)))
	pts.append(to_global(_kersantti.position + Vector3(0, 2.0, 0)))
	var best := 24.0
	for k in 50:
		var d := 4.0 + k * 0.4
		if _mahtuu(look, dir, d, pts):
			best = d
			break
	# Tarkka raja portaiden välistä: muuten kamera hyppisi 0,4 m kerrallaan, kun rivi tai kersantti liikkuu.
	if best > 4.0 and best < 24.0:
		var ala := best - 0.4
		for k in 6:
			var d := (ala + best) * 0.5
			if _mahtuu(look, dir, d, pts):
				best = d
			else:
				ala = d
	if _cam_kohde == Vector3.INF:
		_cam_kohde = look
		_cam_d = best
	_cam_kohde = _cam_kohde.lerp(look, 1.0 - exp(-delta * 9.0))  # marssissa jää noin 15 cm jälkeen
	_cam_d = lerpf(_cam_d, best, 1.0 - exp(-delta * (2.5 if best > _cam_d else 1.2)))  # kauemmas nopeammin kuin lähemmäs
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.04
	_cam.look_at_from_position(to_global(_cam_kohde + dir * _cam_d) + jolt, to_global(_cam_kohde))


## Mahtuvatko pisteet kuvaan, kun kamera on suunnassa dir etäisyydellä d.
func _mahtuu(look: Vector3, dir: Vector3, d: float, pts: Array) -> bool:
	var size := get_viewport().get_visible_rect().size
	_cam.look_at_from_position(to_global(look + dir * d), to_global(look))
	for p: Vector3 in pts:
		if _cam.is_position_behind(p):
			return false
		var q := _cam.unproject_position(p)
		if q.x < size.x * 0.08 or q.x > size.x * 0.92 or q.y < size.y * 0.12 or q.y > size.y * 0.8:
			return false
	return true


# --- Käyttöliittymä -------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


## Kuplan siirto (px), jolla se ei peitä muiden päitä eikä lopun tulosruutua (V-584): pienin siirto ylös tai sivulle.
## Edellinen siirto pidetään niin kauan kuin se kelpaa, jottei kupla hypi osaston liikkuessa.
func _kupla_vaisto(br: Rect2, kuka: Node3D, k: float) -> Vector2:
	var esteet: Array[Rect2] = []
	for h: Node3D in _people + [_kersantti, _luutnantti]:
		if h == null or h == kuka or not h.is_visible_in_tree():
			continue
		var ylos := to_global(h.position + Vector3(0, 1.95, 0))
		var alas := to_global(h.position + Vector3(0, 1.5, 0))
		if _cam.is_position_behind(ylos) or _cam.is_position_behind(alas):
			continue
		var y0 := _cam.unproject_position(ylos)
		var y1 := _cam.unproject_position(alas)
		var r := absf(y1.y - y0.y) * 0.5
		esteet.append(Rect2(y0.x - r, minf(y0.y, y1.y), r * 2.0, r * 2.0))
	if phase == "loppu":
		esteet.append(_loppuruutu())
	esteet.append(Rect2(14 * k, 14 * k, 290 * k, 88 * k))  # tilanne
	var vapaa := func(d: Vector2) -> bool:
		var r := Rect2(br.position + d, br.size)
		if r.position.x < 8 * k or r.end.x > _ui.size.x - 8 * k or r.position.y < 8 * k:
			return false
		return esteet.all(func(e: Rect2) -> bool: return not e.intersects(r))
	var ennen: Vector2 = _kupla_siirto.get(kuka, Vector2.ZERO)
	if vapaa.call(ennen) and (ennen == Vector2.ZERO or not vapaa.call(Vector2.ZERO)):
		return ennen
	var paras := Vector2.ZERO
	var matka := INF
	for iy in 16:
		for ix in range(-12, 13):
			var d := Vector2(ix * 25.0, iy * -20.0) * k
			var m := d.length() + absf(d.x) * 0.3  # mieluummin ylös kuin sivulle
			if m < matka and vapaa.call(d):
				matka = m
				paras = d
	_kupla_siirto[kuka] = paras
	return paras


## Lopun tulosruutu eri korkeudella kuin kersantin loppupuhe, joka on hänen päänsä yläpuolella (kuvakulma riippuu ohjelmasta).
func _loppuruutu() -> Rect2:
	var s := _ui.size
	var k := s.y / 720.0
	var kp := _cam.unproject_position(to_global(_kersantti.position + Vector3(0, 1.8, 0)))
	return Rect2((s.x - 560 * k) * 0.5, s.y * (0.05 if kp.y > s.y * 0.45 else 0.72), 560 * k, 100 * k)


## Puhekupla hahmon pään yläpuolella, nokka puhujaan.
func _kupla(teksti: String, kuka: Node3D, k: float, korkeus: float) -> void:
	var s := _ui.size
	var font := ThemeDB.fallback_font
	var head := to_global(kuka.position + Vector3(0, 2.05, 0))
	if _cam.is_position_behind(head):
		return
	var tip := _cam.unproject_position(head)
	var fs := int(22 * k)
	var w := font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 30 * k
	var br := Rect2(clampf(tip.x - w * 0.5, 8 * k, s.x - w - 8 * k), maxf(8 * k, tip.y - korkeus * k), w, 46 * k)
	br.position += _kupla_vaisto(br, kuka, k)
	var base := Vector2(clampf(tip.x, br.position.x + 16 * k, br.end.x - 16 * k), br.end.y)
	_ui.draw_colored_polygon(PackedVector2Array([base + Vector2(-10 * k, 0), base + Vector2(10 * k, 0), tip]), Color.WHITE)
	MG.box(_ui, br, Color.WHITE, int(12 * k), int(3 * k), Color(0.12, 0.1, 0.08), 2)
	_ui.draw_string(font, br.position + Vector2(15 * k, 31 * k), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.12, 0.1, 0.08))


func _draw_ui() -> void:
	var s := _ui.size
	var font := ThemeDB.fallback_font
	var k := s.y / 720.0
	# Tilanne vasemmalla ylhäällä.
	var r := Rect2(14 * k, 14 * k, 290 * k, 88 * k)
	MG.box(_ui, r, Color(0.07, 0.08, 0.06, 0.85), int(10 * k), int(4 * k), Color(0.6, 0.6, 0.45), 1)
	_ui.draw_string(font, r.position + Vector2(12, 26) * k, "%s · %d/%d" % [String(_ohj.nimi).to_upper(), clampi(komento_i + 1, 1, _kulku.size()), _kulku.size()],
		HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24 * k, int(17 * k), Color(1.0, 0.88, 0.5))
	_ui.draw_string(font, r.position + Vector2(12, 52) * k, "Oikein %d / %d" % [oikein, komentoja], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(0.95, 0.94, 0.88))
	_ui.draw_string(font, r.position + Vector2(12, 76) * k, "Virheitä %d" % virheet.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k),
		Color(1.0, 0.55, 0.45) if not virheet.is_empty() else Color(0.95, 0.94, 0.88))
	if _say != "":
		_kupla(_say, _kersantti, k, 80.0)
	if _l_say_t > 0.0 and _l_say != "" and _luutnantti != null:
		_kupla(_l_say, _luutnantti, k, 80.0)
	if _kuoro_t > 0.0 and _kuoro != "":
		_kupla(_kuoro, _people[ME], k, 130.0)
	# Nuoli oman hahmon yläpuolelle, väri palautteen mukaan.
	var me := to_global((_people[ME] as Node3D).position + Vector3(0, 2.1, 0))
	if not _cam.is_position_behind(me):
		var q := _cam.unproject_position(me)
		var col := _flash_col if _flash > 0.0 else Color(1.0, 0.85, 0.3)
		_ui.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-12, -20) * k, q + Vector2(12, -20) * k]), col)
		_ui.draw_polyline(PackedVector2Array([q, q + Vector2(-12, -20) * k, q + Vector2(12, -20) * k, q]), Color(0.15, 0.1, 0.05), 2.0)
	if _note_t > 0.0 and _note != "":
		var nw := 360 * k
		var nr := Rect2(s.x * 0.5 - nw * 0.5, s.y - 210 * k, nw, 40 * k)
		MG.box(_ui, nr, Color(0.07, 0.08, 0.06, 0.88), int(10 * k), int(3 * k), _flash_col, 2)
		_ui.draw_string(font, nr.position + Vector2(0, 27 * k), _note, HORIZONTAL_ALIGNMENT_CENTER, nw, int(19 * k), _flash_col)
	if phase == "loppu":
		var bw := _loppuruutu().size.x
		var bp := _loppuruutu().position
		MG.box(_ui, Rect2(bp, Vector2(bw, 100 * k)), Color(0.96, 0.92, 0.8, 0.95), 8, 0, Color(0.35, 0.25, 0.15), 3)
		_ui.draw_string(font, bp + Vector2(20, 42) * k, "Sulkeiset: %d / %d oikein" % [oikein, komentoja], HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k, int(26 * k), Color(0.12, 0.08, 0.05))
		_ui.draw_string(font, bp + Vector2(20, 78) * k, "Arvosana: %s" % grade(), HORIZONTAL_ALIGNMENT_LEFT, bw - 40 * k, int(22 * k), Color(0.35, 0.22, 0.1))
