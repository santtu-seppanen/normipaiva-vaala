extends "res://scripts/kivikasi.gd"
## Kiuaskivien vaihto savusaunassa (Santun homma saunakorjaus, vaihe kiuas): pelaaja seisoo kumarassa kiukaan suun edessä.
## 1) Eturivin kuusi rapautunutta kiveä nostetaan pois päältä alkaen: kivi murenee käteen ja lohkot pudotetaan sinkkisankoon
##    lattialle. 2) Rannalta kerätyt uudet kivet odottavat alalauteella: kivi käteen, tähtäys kiukaan tyhjään paikkaan ja kivi
##    paikalleen. Isot kiskoille, pienet niiden päälle; kivi ei pysy paikassa, jonka alta puuttuu kiviä.
## Käsi, ote, nojaus ja katseen seuranta tulevat kivikasi.gd:stä (sama kuin rannan keruupelissä kivet_game.gd). Kiuas, paikat ja
## ladonta: kiuas.gd. Tila (tila[paikka]) on mokki.gd:n kiuas: kesken jäänyt vaihto näkyy saunassa ja jatkuu siitä.
## Pelin kehys: origo = Kiuas.PELAAJA lattialla, +Z = kiukaan +X (suusta sisään), -X = pelaajan oikea = oviseinä, +X = lauteet.

const Kiuas := preload("res://scripts/kiuas.gd")
const Tyo := preload("res://scripts/savusauna_tyo.gd")
const HAAMU := preload("res://shaders/haamukivi.gdshader")
const HAAMU_REUNA := preload("res://shaders/haamukivi_reuna.gdshader")

signal valmis

const KESTOT := {"kurotus": 0.42, "tartu": 0.14, "nosto": 0.5, "sankoon": 0.7, "pudotus": 0.5, "paikalle": 0.8, "takaisin": 0.8, "irrotus": 0.22,
	"paluu": 0.36}
const KIUKAASTA := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))  # kiukaan kehyksen akselit pelin kehyksessä
const PUDOTUS := 0.42  # käsi näin korkealla sangon suun yllä, kun murska putoaa
const LYHTY := Vector3(-0.27, Kiuas.PENKKI_Y, -0.79)  # myrskylyhty alalauteella kiukaan vieressä (kiukaan kehys)
const OVI := Vector3(-1.75, 0.81, 0.9)  # oviaukko ja ikkuna (päivänvalo), kiukaan kehys
const IKKUNA := Vector3(-2.42, 1.16, -0.8)
const OSUMA := 0.075  # tähtäimen säde saa mennä näin kaukaa tyhjän paikan keskipisteestä (m)
const RIVIT := {
	"start": [["santtu", "Rapautuneet pois, ne murenee käsiin. Päältä alkaen."], ["santtu", "Eturivin kivet on palaneet muruiksi. Sankoon vaan."]],
	"paalta": [["santtu", "Ota päältä ensin."], ["santtu", "Ei alimmaista ensin, koko röykkiö tulee syliin."]],
	"mureni": [["santtu", "Katso nyt, ihan muruina."], ["santtu", "Tuo on ollu tulessa kolmekymmentä kesää."], ["santtu", "Ei tuommonen enää löylyä anna."]],
	"vanhat": [["santtu", "Vanhat pois ensin."], ["santtu", "Ei uutta vanhan päälle. Rapautuneet pois."]],
	"vaihe2": [["santtu", "Vanhat pois. Nyt uudet: isot alas, pienet päälle."]],
	"vaarin": [["santtu", "Isot alas, pienet päälle. Ilman pitää kulkea."], ["santtu", "Väärin päin. Iso kivi kiskoille, pieni sen päälle."]],
	"ilmassa": [["santtu", "Ei se ilmassa pysy. Alle ensin kivet."], ["santtu", "Sen alta puuttuu kivi."]],
	"ladottu": [["santtu", "Noin. Väljästi, että liekki pääsee välistä."], ["santtu", "Hyvä. Ei liian tiukkaan."], ["santtu", "Siihen se istuu."]],
	"done": [["santtu", "Kiuas on kunnossa! Ilma kulkee kivien välistä."]],
	"idle": [["santtu", "Ei ne kivet itestään vaihdu."], ["santtu", "Sanko on siinä oikealla."]],
}
## Sama kerrontana, kun kukaan ei ole kuulolla.
const KERRONTA := {"paalta": "Päällimmäinen kivi ensin: tämän päällä on vielä kivi.", "vanhat": "Rapautuneet kivet pois ennen uusia.",
	"vaihe2": "Vanhat pois. Nyt uudet: isot alas, pienet päälle.", "vaarin": "Isot kivet kiskoille, pienet niiden päälle.",
	"ilmassa": "Kivi ei pysy: sen alta puuttuu kivi.", "done": "Kiuas on kunnossa! Ilma kulkee kivien välistä."}

var tila: Array = []  # paikan kivi (kiuas.gd: VANHA, TYHJA tai uuden kiven numero, + KAANNETTY); mokki.gd:n kiuas
var pudonneita := 0  # sankoon pudotettuja rapautuneita kiviä tässä pelissä
var _kiuas := Transform3D()  # kiukaan kehys pelin kehyksessä
var _sanko: Node3D
var _sangossa: Node3D
var _tayte: Array = []  # murskan lohkot sangossa: [paikka, säde]
var _paikoissa := {}  # paikka -> [kivi, asento kiukaan kehyksessä]
var _lyhty: Node3D
var _kohde := -1  # tähtäimen alla oleva kivi (kiukaassa tai lauteella)
var _paikka_kohde := -1  # tähtäimen alla oleva tyhjä paikka, kun kivi on kädessä
var _paikka := -1  # paikka, johon kädessä olevaa kiveä viedään
var _kohde_x := Transform3D()  # ja kiven asento siinä (pelin kehys)
var _haamu: MeshInstance3D
var _haamu_aine: ShaderMaterial
var _haamu_reuna: ShaderMaterial
var _haamut := {}  # paikka -> asento kiukaan kehyksessä (kädessä olevalle kivelle)
var _palat: Array = []  # kädessä murenevan kiven lohkot: [lohko, lepopaikka, suunta]
var _putoavat: Array = []  # {n, x0, x1, t, kesto}
var _idle := 0.0
var _loppu := -1.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	silma = Kiuas.SILMA
	eye = silma
	kestot = KESTOT
	kumarrus_alku = 0.2
	kumarrus_kerroin = 2.0
	_kiuas = Transform3D(KIUKAASTA, -(KIUKAASTA * Kiuas.PELAAJA))
	avaimet["sanko"] = [Vector3.ZERO, 0.0, 0.0, 0.0, B_ALAS, Vector3(0.6, -0.8, 0.2)]
	lines = RIVIT
	watcher_spots = {"santtu": Kiuas.peliin(Vector3(-1.75, 0.034, 1.45))}  # terassilla oviaukossa pelaajan takana oikealla
	watch_at = Kiuas.peliin(Kiuas.paikka(1))
	help_text = _ohje()
	tuuli = false  # sisällä ei tuule
	huojunta = 0.5


func _ohje() -> String:
	var lopeta := "%s lopeta" % Lopetus.cap()
	if _vaihe == "kadessa":
		return "%s lado kiukaaseen   %s takaisin lauteelle   %s" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"), lopeta]
	if tila.size() == Kiuas.PAIKKOJA and Kiuas.vanhoja(tila) == 0:
		return "%s nosta kivi lauteelta   %s" % [Settings.cap("interact", "Hiiri vasen"), lopeta]
	return "%s nosta rapautunut kivi pois   %s" % [Settings.cap("interact", "Hiiri vasen"), lopeta]


func _peli_kesken() -> bool:
	return _loppu < 0.0


func _start() -> void:
	_rng.seed = 31
	yaw_center = 0.0
	yaw_limit = 1.7  # lauteen kivet ovat suoraan vasemmalla
	pitch_min = -1.25
	pitch_max = 0.25
	_yaw = 0.0
	_pitch = -0.78
	_kadet_alku(1.15)  # seisten kumarassa: selkä kallistuu, lantio pysyy paikallaan
	if kota != null and kota.has_method("sauna_katto_esiin"):
		kota.sauna_katto_esiin()  # kamera on sisällä: katto ja nokinen sisäkatto näkyviin
	if kota != null and kota.has_method("kiuas_piiloon"):
		kota.kiuas_piiloon(true)  # saunan omat kivet piiloon: pelillä on samat kivet käsiteltävinä
	if tila.size() != Kiuas.PAIKKOJA:
		tila.assign(Kiuas.tila_alku())
	_lyhty = Tyo.lyhty(self, _kiuas * LYHTY)
	Tyo.paivanvalo(self, _kiuas * OVI, _kiuas * IKKUNA)
	# Lyhdyn kajo kiukaan päälle: lyhty on alalauteella reunamuurin takana, joten ilman tätä eturivin kivet jäisivät muurin
	# varjoon ja uudet tummat kivet hukkuisivat nokiseen röykkiöön. Heikko ja varjoton: lauteista ja seinästä heijastuva valo.
	var kajo := OmniLight3D.new()
	kajo.position = _kiuas * Vector3(-0.42, 1.05, -0.3)
	kajo.light_color = Color(1.0, 0.8, 0.55)
	kajo.light_energy = 0.55
	kajo.omni_range = 1.5
	kajo.omni_attenuation = 1.2
	kajo.light_specular = 0.3
	add_child(kajo)
	_sanko = Kivi.sanko(false)
	_sanko.transform = _kiuas * Transform3D(Basis(Vector3.UP, -0.6), Kiuas.SANKO)
	add_child(_sanko)
	_sangossa = Node3D.new()
	_sanko.add_child(_sangossa)
	# Kivet tilan mukaan: kiukaassa olevat paikoilleen, vielä latomatta olevat uudet lauteelle ja jo poistettujen murska sankoon.
	for k in Kiuas.PAIKKOJA:
		var t: int = tila[k]
		if t == Kiuas.TYHJA:
			continue
		var n := Kiuas.vanha_kivi(k) if t == Kiuas.VANHA else Kiuas.uusi_kivi(Kiuas.kiven_nro(t))
		var x := Kiuas.istuta(k, n, _paikoissa, Kiuas.kaannetty(t))
		_paikoissa[k] = [n, x]
		n.transform = _kiuas * x
		add_child(n)
		var i := _kirjaa_kivi(n, "kiukaassa")
		_kivet[i].paikka = k
		_kivet[i]["uusi"] = -1 if t == Kiuas.VANHA else Kiuas.kiven_nro(t)
	for u in Kiuas.PAIKKOJA:
		if Kiuas.paikka_kivelle(tila, u) < 0:
			var n := Kiuas.uusi_kivi(u)
			n.transform = _kiuas * Kiuas.tasolle(n, Kiuas.PENKIN_KIVET[u])
			add_child(n)
			_kivet[_kirjaa_kivi(n, "penkilla")]["uusi"] = u
	for k in range(Kiuas.PAIKKOJA - 1, -1, -1):
		if int(tila[k]) != Kiuas.VANHA:
			for pala: Array in Kiuas.murskaa(Kiuas.vanha_kivi(k), _tayte, _rng):
				(pala[0] as Node3D).transform = pala[1]
				_sangossa.add_child(pala[0])
	_haamu = MeshInstance3D.new()
	_haamu_aine = ShaderMaterial.new()
	_haamu_aine.shader = HAAMU  # läpikuultava kivi: muoto valoisasta ja varjoisasta puolesta
	_haamu_reuna = ShaderMaterial.new()
	_haamu_reuna.shader = HAAMU_REUNA  # ääriviiva
	_haamu_reuna.render_priority = 1  # kiven jälkeen: kiven syvyys peittää viivan keskeltä
	_haamu_aine.next_pass = _haamu_reuna
	_haamu.material_override = _haamu_aine
	_haamu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haamu.visible = false
	add_child(_haamu)
	_rng.randomize()
	_paivita_teksti()
	set_help(_ohje())
	_say_kind("start" if Kiuas.vanhoja(tila) > 0 else "vaihe2")


func _cleanup() -> void:
	if kota != null and kota.has_method("kiuas_piiloon"):
		kota.kiuas_piiloon(false)  # saunan kivet takaisin tilan mukaan


func ground_y(_p: Vector2) -> float:
	return 0.0  # lattia on pelin origon tasossa (maasto on lattian alla)


# --- Tila -----------------------------------------------------------------------------------

func kivet_kiukaassa() -> Array:
	var out: Array = []
	for i in _kivet.size():
		if _kivet[i].tila == "kiukaassa":
			out.append({"i": i, "paikka": _kivet[i].paikka, "uusi": _kivet[i].uusi, "iso": _kivet[i].iso, "p": (_kivet[i].n as Node3D).position})
	return out


func kivet_penkilla() -> Array:
	var out: Array = []
	for i in _kivet.size():
		if _kivet[i].tila == "penkilla":
			out.append({"i": i, "uusi": _kivet[i].uusi, "iso": _kivet[i].iso, "p": (_kivet[i].n as Node3D).position})
	return out


## Tyhjän paikan keskipiste pelin kehyksessä (tähtäys).
func paikan_kohta(k: int) -> Vector3:
	return _kiuas * Kiuas.paikka(k)


func _paivita_teksti() -> void:
	var vanhoja := Kiuas.vanhoja(tila)
	if vanhoja > 0:
		_task.text = "Kiuaskivet: rapautuneet pois     %d / %d" % [Kiuas.PAIKKOJA - vanhoja, Kiuas.PAIKKOJA]
	else:
		_task.text = "Kiuaskivet: uudet paikalleen     %d / %d" % [Kiuas.PAIKKOJA - tila.count(Kiuas.TYHJA), Kiuas.PAIKKOJA]


## Santtu sanoo, jos on kuulolla; muuten sama kerrontana.
func _sano(laji: String) -> void:
	if not watcher_spots.is_empty():
		_say_kind(laji)
	elif KERRONTA.has(laji):
		_sub.text = KERRONTA[laji]
		_sub_t = 3.2


# --- Asennot ----------------------------------------------------------------------------------

## Sangon yllä käsi on kiinni maailmassa, sormet hartiasta poispäin; muut avainasennot ovat katseen kehyksessä (kivikasi.gd).
func _avain(nimi: String) -> Transform3D:
	if nimi == "sanko":
		var sp := _sanko.position + Vector3(0, Kivi.SANKO_H + PUDOTUS, 0)
		return Transform3D(_kohti(sp) * _kulmat_b(avaimet[nimi]), sp)
	return super._avain(nimi)


func _ky_avain() -> String:
	match _vaihe:
		"nosto":
			return "tutki" if _puolivali() and _kivet[_kasi].uusi >= 0 else "keski"
		"kadessa":
			return "tutki"
		"sankoon":
			return "sanko" if _puolivali() else "keski"
		"pudotus":
			return "sanko"
		"paikalle", "takaisin":
			return "tartu" if _puolivali() else "keski"
	return super._ky_avain()


func _vaihe_vaihtui() -> void:
	set_help(_ohje())
	_haamut.clear()


## Katse seuraa työtä: murska sankoon oikealle, uusi kivi lauteelta kiukaalle ja ladonnan jälkeen takaisin lauteen kiville.
## Sangolta katse palaa itsestään kiukaalle (kivikasi.gd purkaa seurannan); lauteen ja kiukaan välillä se jää uuteen suuntaan.
func _katseen_kohde() -> Vector3:
	match _vaihe:
		"sankoon", "pudotus":
			return _sanko.position + Vector3(0, Kivi.SANKO_H, 0)
		"nosto":
			if _kivet[_kasi].uusi >= 0:
				return paikan_kohta(1)
		"takaisin":
			return _kohde_x.origin
		"irrotus", "paluu":
			if _kasi >= 0 and _kivet[_kasi].uusi >= 0 and _kivet[_kasi].tila == "kiukaassa":
				var keski := Vector3.ZERO
				var n := 0
				for kv: Dictionary in kivet_penkilla():
					keski += kv.p
					n += 1
				if n > 0:
					return keski / n
	return Vector3.INF


## Kädessä olevan kiven asento paikassa k (kiukaan kehys): tuettuna lepää alempien päällä, muuten paikan nimelliskohdassa.
## Kivi käännetään puoli kierrosta, jos käsi muuten tulisi sen päälle sormet hartiaan päin (kivi on jo otteessa).
func _paikan_asento(k: int) -> Transform3D:
	if not _haamut.has(k):
		var n: Node3D = _kivet[_kasi].n
		var x := Transform3D(Basis(Vector3.UP, Kiuas.kierto(Kiuas.paikka(k))), Kiuas.paikka(k))
		if Kiuas.tuettu(tila, k) and (k < Kiuas.ISOT_PAIKAT) == bool(_kivet[_kasi].iso):
			x = Kiuas.istuta(k, n, _paikoissa, false)
			if _sormet_hartiaan(_kiuas * x):
				x = Kiuas.istuta(k, n, _paikoissa, true)
		elif _sormet_hartiaan(_kiuas * x):
			x = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * x.translated(-x.origin)
			x.origin = Kiuas.paikka(k)
		_haamut[k] = x
	return _haamut[k]


## Osoittaisivatko sormet hartiaan päin, jos kädessä oleva kivi laskettaisiin asentoon x (pelin kehys) nykyisellä otteella?
func _sormet_hartiaan(x: Transform3D) -> bool:
	var d := x.origin - (silma + _katse() * HARTIA)
	d.y = 0.0
	return (x.basis.z.dot(d) < 0.0) != bool(_kivet[_kasi].f)


# --- Toiminnot --------------------------------------------------------------------------------

func _action() -> void:
	if _done or _loppu >= 0.0:
		return
	_idle = 0.0
	match _vaihe:
		"vapaa":
			if _kohde < 0:
				return
			var kv: Dictionary = _kivet[_kohde]
			if kv.tila == "kiukaassa" and not Kiuas.saa_ottaa(tila, kv.paikka):
				_sano("paalta")
				return
			if kv.tila == "penkilla" and Kiuas.vanhoja(tila) > 0:
				_sano("vanhat")
				return
			_kasi = _kohde
			_valitse_kaanto(_kasi)
			Kivi.korosta(kv.n, 0.0)
			_kohde = -1
			_siirry("kurotus")
		"kadessa":
			if _paikka_kohde < 0:
				return
			var kv: Dictionary = _kivet[_kasi]
			if (_paikka_kohde < Kiuas.ISOT_PAIKAT) != bool(kv.iso):
				_sano("vaarin")
				return
			if not Kiuas.tuettu(tila, _paikka_kohde):
				_sano("ilmassa")
				return
			_paikka = _paikka_kohde
			_kohde_x = _kiuas * _paikan_asento(_paikka)
			_siirry("paikalle")


## Kädessä oleva uusi kivi takaisin lauteelle omalle paikalleen.
func _alt_action() -> void:
	if _done or _loppu >= 0.0 or _vaihe != "kadessa":
		return
	_idle = 0.0
	var n: Node3D = _kivet[_kasi].n
	var x := Kiuas.tasolle(n, Kiuas.PENKIN_KIVET[_kivet[_kasi].uusi])
	if _sormet_hartiaan(_kiuas * x):
		x = Kiuas.tasolle(n, Kiuas.PENKIN_KIVET[_kivet[_kasi].uusi], true)
	_kohde_x = _kiuas * x
	_siirry("takaisin")


## Tähtäimen alla oleva kivi (vapaa käsi) tai tyhjä paikka (kivi kädessä).
func _paivita_kohde() -> void:
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	var uusi := -1
	var paikka := -1
	if _loppu < 0.0 and _vaihe == "vapaa":
		var paras := INF
		for i in _kivet.size():
			if _kivet[i].tila != "kiukaassa" and _kivet[i].tila != "penkilla":
				continue
			if _kivet[i].tila == "kiukaassa" and _kivet[i].uusi >= 0:
				continue  # jo ladottu uusi kivi pysyy paikallaan
			var n: Node3D = _kivet[i].n
			var v := n.position - o
			var matka := v.dot(d)
			if matka < 0.1:
				continue
			var ohi := (v - d * matka).length()
			if ohi < (n.get_meta("puoli") as Vector3).x + 0.02 and ohi < paras:
				paras = ohi
				uusi = i
	elif _loppu < 0.0 and _vaihe == "kadessa":
		var paras := OSUMA
		for k in Kiuas.PAIKKOJA:
			if int(tila[k]) != Kiuas.TYHJA:
				continue
			var v := paikan_kohta(k) - o
			var ohi := (v - d * v.dot(d)).length()
			if ohi < paras:
				paras = ohi
				paikka = k
	if uusi != _kohde:
		if _kohde >= 0 and _kivet[_kohde].n != null and _kivet[_kohde].tila != "kadessa":
			Kivi.korosta(_kivet[_kohde].n, 0.0)
		_kohde = uusi
		if _kohde >= 0:
			Kivi.korosta(_kivet[_kohde].n, 1.0)
	_paikka_kohde = paikka
	# Haamu näyttää, mihin kädessä oleva kivi asettuisi: lämmin = käy, punertava = ei käy (väärä koko tai alta puuttuu kivi).
	_haamu.visible = paikka >= 0
	if paikka >= 0:
		var kv: Dictionary = _kivet[_kasi]
		var kay := (paikka < Kiuas.ISOT_PAIKAT) == bool(kv.iso) and Kiuas.tuettu(tila, paikka)
		_haamu.mesh = ((kv.n as Node3D).get_child(0) as MeshInstance3D).mesh
		_haamu.transform = _kiuas * _paikan_asento(paikka)
		var syke := 0.5 + 0.5 * sin(_t * 5.0)
		var hv := Color(1.0, 0.86, 0.55) if kay else Color(1.0, 0.3, 0.22)
		_haamu_aine.set_shader_parameter("vari", hv)
		_haamu_aine.set_shader_parameter("syke", syke)
		_haamu_reuna.set_shader_parameter("vari", hv.lightened(0.25))
		if is_inside_tree():  # valo lyhdyn puolelta (kiukaan kehyksessä -Z ja ylhäältä) maailman kehyksessä
			_haamu_aine.set_shader_parameter("valo_suunta", (global_transform.basis * _kiuas.basis * Vector3(-0.2, 0.6, -0.75)).normalized())


func _tick(delta: float) -> void:
	_vt += delta
	_paivita_kohde()
	var kurotus := Vector3.INF  # kohta, johon käden pitää yltää
	var u := _osuus()
	var e := smoothstep(0.0, 1.0, u)
	match _vaihe:
		"kurotus":
			var kohde := _kiven_ote(_kasi)
			_v = _sekoita(_avain("lepo"), kohde, e)
			_v.origin.y += 0.1 * (1.0 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.3, u)
			_sormet = 0.35
			kurotus = kohde.origin
			if u >= 1.0:
				_siirry("tartu")
		"tartu":
			_v = _kiven_ote(_kasi)
			_sormet = lerpf(0.35, 1.0, e)
			kurotus = _v.origin
			if u >= 1.0:
				var kv: Dictionary = _kivet[_kasi]
				if kv.tila == "kiukaassa":
					tila[kv.paikka] = Kiuas.TYHJA
					_paikoissa.erase(kv.paikka)
					kv.paikka = -1
					Roiskeet.polly3d(self, _v.origin - Vector3(0, 0.03, 0), Color(0.2, 0.19, 0.18, 0.7), 8, 0.5, 0.03, false, -2.0, 0.6)  # nokea
				kv.tila = "kadessa"
				Sfx.play("kivi", -12.0, 1.1 if not kv.iso else 0.9)
				_siirry("nosto")
		"nosto":
			var keski := _avain("keski")
			if _kivet[_kasi].uusi >= 0:  # uusi kivi nousee kämmenelle katsottavaksi
				var tutki := _avain("tutki")
				_v = _sekoita(_v0, keski, e * 2.0) if e < 0.5 else _sekoita(keski, tutki, e * 2.0 - 1.0)
				_sormet = lerpf(1.0, AUKI, smoothstep(0.55, 1.0, u))
				if u >= 1.0:
					_seurattu = Vector2.ZERO  # katse jää kiukaalle
					_siirry("kadessa")
			else:  # rapautunut kivi murenee käteen ja lähtee saman tien sankoon
				_v = _sekoita(_v0, keski, e)
				_sormet = 1.0
				if u >= 1.0:
					_murene()
					_siirry("sankoon")
		"kadessa":
			_v = _sekoita(_v, _avain("tutki"), 1.0 - exp(-delta * 14.0))
			_sormet = AUKI
		"sankoon":
			var sanko := _avain("sanko")
			_v = _sekoita(_avain("keski"), sanko, e)  # lähtö vartalon edestä: vartalo kääntyy sangolle katseen mukana
			_v.origin.y += 0.06 * sin(PI * e)
			_sormet = 1.0
			kurotus = sanko.origin
			for pala: Array in _palat:  # lohkot löystyvät kiven pitkän akselin suuntaan (kämmenen poikki: eivät sormien läpi)
				(pala[0] as Node3D).position = (pala[1] as Vector3) + (pala[2] as Vector3) * smoothstep(0.0, 0.35, u)
			if u >= 1.0:
				_pudota()
				_siirry("pudotus")
		"pudotus":
			_v = _avain("sanko")
			_sormet = lerpf(1.0, 0.25, smoothstep(0.0, 0.3, u))
			kurotus = _v.origin
			if u >= 1.0:
				_siirry("paluu")
		"paikalle", "takaisin":
			var keski := _avain("keski")
			var kohde := _ote_kivelle(_kasi, _kohde_x)
			_v = _sekoita(_avain("tutki"), keski, e * 2.0) if e < 0.5 else _sekoita(keski, kohde, e * 2.0 - 1.0)
			_v.origin.y += 0.07 * smoothstep(0.3, 0.6, u) * (1.0 - smoothstep(0.7, 1.0, u))  # kivi lasketaan paikalleen ylhäältä
			_sormet = lerpf(_sormet, 1.0, 1.0 - exp(-delta * 16.0))
			if e >= 0.5:
				kurotus = kohde.origin
			if u >= 1.0:
				_laske()
				_siirry("irrotus")
		"irrotus":
			_sormet = lerpf(1.0, 0.35, e)
			kurotus = _v.origin
			if u >= 1.0:
				_siirry("paluu")
		"paluu":
			_v = _sekoita(_v0, _avain("lepo"), e)
			_v.origin.y += 0.06 * sin(PI * e)
			_sormet = lerpf(_sormet, 0.35, 1.0 - exp(-delta * 12.0))
			if u >= 1.0:
				if _katseen_kohde() != Vector3.INF:
					_seurattu = Vector2.ZERO  # katse jää lauteen kiville
				_kasi = -1
				_siirry("vapaa")
	# Kivi kädessä seuraa otekehystä.
	if _kasi >= 0 and _kivet[_kasi].tila == "kadessa":
		(_kivet[_kasi].n as Node3D).transform = _v * _kivi_otteessa(_kasi)
	_nojaa(kurotus, delta)
	_kadet(false, delta)
	_putoa(delta)
	_seuraa_katseella(delta)
	Tyo.lepatus(_lyhty, _t)
	if _loppu >= 0.0:
		_loppu -= delta
		if _loppu < 0.0:
			valmis.emit()
			_quit()
		return
	_idle += delta
	if _idle > 18.0 and _vaihe == "vapaa":
		_idle = 0.0
		_say_kind("idle")


## Rapautunut kivi murenee käteen: lohkot irtoavat toisistaan, pölyä ja rapinaa.
func _murene() -> void:
	var n: Node3D = _kivet[_kasi].n
	_palat.clear()
	for m: Node3D in n.find_children("pala*", "MeshInstance3D", true, false):
		var suunta := Vector3(signf(m.position.x) * _rng.randf_range(0.003, 0.006), -_rng.randf_range(0.0, 0.002), 0.0)
		_palat.append([m, m.position, suunta])
	Sfx.play("kivi", -8.0, 1.1)
	Sfx.play("kivi", -8.0, 0.9)
	_shake = maxf(_shake, 0.08)
	Roiskeet.polly3d(self, n.position, Color(0.5, 0.44, 0.38, 0.75), 14, 0.6, 0.025, false, -2.5, 0.7)
	Roiskeet.palat3d(self, n.position, Color(0.4, 0.35, 0.3), 7, 0.9, Vector3(0.008, 0.006, 0.007))
	if _rng.randf() < 0.5:
		_sano("mureni")


## Käsi aukeaa sangon yllä: lohkot putoavat yksi kerrallaan sangon pohjalle (paikat: kiuas.gd pudota_sankoon).
func _pudota() -> void:
	var kv: Dictionary = _kivet[_kasi]
	var n: Node3D = kv.n
	var alku := {}
	for m: Node3D in n.find_children("pala*", "MeshInstance3D", true, false):
		alku[m] = _sangossa.global_transform.affine_inverse() * m.global_transform
	remove_child(n)
	var viive := 0.0
	for pala: Array in Kiuas.murskaa(n, _tayte, _rng):
		var m: Node3D = pala[0]
		m.transform = alku[m]
		_sangossa.add_child(m)
		var x1: Transform3D = pala[1]
		_putoavat.append({"n": m, "x0": alku[m], "x1": x1, "t": -viive, "kesto": sqrt(2.0 * maxf((alku[m] as Transform3D).origin.y - x1.origin.y, 0.02) / 9.8)})
		viive += _rng.randf_range(0.03, 0.07)
	_palat.clear()
	kv.n = null
	kv.tila = "murska"
	pudonneita += 1
	_paivita_teksti()
	if Kiuas.vanhoja(tila) == 0:
		_sano("vaihe2")


## Putoavat lohkot: vapaa pudotus kädestä sangon pohjalle, kolahdus ja pölähdys.
func _putoa(delta: float) -> void:
	for i in range(_putoavat.size() - 1, -1, -1):
		var p: Dictionary = _putoavat[i]
		p.t += delta
		if p.t < 0.0:
			continue
		var s := clampf(p.t / float(p.kesto), 0.0, 1.0)
		var x0: Transform3D = p.x0
		var x1: Transform3D = p.x1
		var n: Node3D = p.n
		n.transform = Transform3D(Basis(x0.basis.get_rotation_quaternion().slerp(x1.basis.get_rotation_quaternion(), s)),
			Vector3(lerpf(x0.origin.x, x1.origin.x, s), lerpf(x0.origin.y, x1.origin.y, s * s), lerpf(x0.origin.z, x1.origin.z, s)))
		if s >= 1.0:
			_putoavat.remove_at(i)
			var ensimmainen := _tayte.size() <= 4
			Sfx.play("tolkki" if ensimmainen else "kivi", -9.0 if ensimmainen else -11.0, _rng.randf_range(0.6, 0.8) if ensimmainen else _rng.randf_range(0.9, 1.3))
			_shake = maxf(_shake, 0.05)
			Roiskeet.polly3d(self, _sanko.position + Vector3(0, Kivi.SANKO_H * 0.8, 0), Color(0.5, 0.45, 0.4, 0.5), 4, 0.4, 0.03, false, -1.0, 0.6)


## Kädessä oleva uusi kivi asettuu paikalleen kiukaaseen (paikalle) tai takaisin lauteelle (takaisin).
func _laske() -> void:
	var kv: Dictionary = _kivet[_kasi]
	var n: Node3D = kv.n
	n.transform = _kohde_x
	_v = _ote_kivelle(_kasi, _kohde_x)
	if _vaihe == "takaisin":
		kv.tila = "penkilla"
		_seurattu = Vector2.ZERO  # katse jää lauteelle
		Sfx.play("step_wood", -12.0, 1.4)
		return
	var x := _kiuas.affine_inverse() * _kohde_x
	var kaannetty := absf(angle_difference(x.basis.get_euler().y, Kiuas.kierto(Kiuas.paikka(_paikka)))) > PI / 2.0
	tila[_paikka] = int(kv.uusi) + (Kiuas.KAANNETTY if kaannetty else 0)
	_paikoissa[_paikka] = [n, x]
	kv.tila = "kiukaassa"
	kv.paikka = _paikka
	_paikka = -1
	Sfx.play("kivi", -8.0, 0.9 if kv.iso else 1.1)
	_shake = maxf(_shake, 0.06 if kv.iso else 0.03)
	Roiskeet.polly3d(self, n.position - Vector3(0, 0.04, 0), Color(0.2, 0.19, 0.18, 0.6), 6, 0.4, 0.025, false, -1.5, 0.5)
	_paivita_teksti()
	if Kiuas.valmis(tila):
		_loppu = 2.4
		_sano("done")
	elif _rng.randf() < 0.6:
		_sano("ladottu")
