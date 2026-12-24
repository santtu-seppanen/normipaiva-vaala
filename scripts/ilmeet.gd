extends Node
## Kasvojen ilmeet MPFB-hahmoille (kokeilu 2026-12-22, docs/ilmeet.md).
## Lähde: MakeHumanin ilmeyksiköt, hampaat ja kieli (CC0; yksiköitä 34: silmät, kulmat, suu, nenä), tools/blender/ilmeet_data.py pakkaa ne tiedostoon
## assets/characters/mpfb/ilmeet.bin. Rungon glb:tä ei muuteta: yksiköt lisätään rungon verkkoon muotoavaimiksi (blend shape)
## vasta, kun hahmolle pyydetään ilmeet (liita). Rungon piste yhdistetään MakeHumanin perusverkon pisteeseen UV:n mukaan.
## Kulmakarvat ja ripset ovat omia verkkojaan: ne seuraavat rungon kolmea lähintä pistettä.
## Käyttö: var ilm := Ilmeet.liita(hahmo); ilm.aseta("hymy"); ilm.puhu(2.5). Räpytys on päällä itsestään (rapsytys).
## Pelissä: päähahmo saa kasvot ulkonäön avaimesta "kuka" (character.gd _kasvot), ja kun peli puhuu (Sfx.speak:
## puhekupla, keskusteluikkuna, välianimaation tekstitys), puhujan suu liikkuu ja ilme tulee repliikistä (sano, tunne).
## Puhuja löytyy kutsujan vihjeestä (hahmo tai kuplan paikka) tai repliikin ääniryhmästä (ryhmä = kuka), ks. etsi.
## Muotoavaimet ovat normalisoidussa tilassa (BLEND_SHAPE_MODE_NORMALIZED) ja taulut absoluuttisia: Godot pakkaa normaalit
## yksikkövektoreiksi, joten nollasiirtoa ei voi tallentaa (suhteellisessa tilassa koko kasvot tummuivat).
## Koordinaatit: rungon verkon avaruus, x hahmon vasen, y ylös, z kasvojen etupuoli (sama kuin MakeHumanissa), metrit.

const DATA := "res://assets/characters/mpfb/ilmeet.bin"
const Q := 10000.0  # UV-ruudukko: solu 1e-4
const UV_TOL := 8e-5

## Kanava = pelin säädin = yksi muotoavain. Arvo: MakeHumanin yksiköt painoineen.
const KANAVAT := {
	"silma_v": {"eye-left-closure": 1.0},
	"silma_o": {"eye-right-closure": 1.0},
	"silmat_auki": {"eye-left-opened-up": 1.0, "eye-right-opened-up": 1.0},
	"silmat_viiru": {"eye-left-slit": 1.0, "eye-right-slit": 1.0},
	"kulmat_alas": {"eyebrows-left-down": 1.0, "eyebrows-right-down": 1.0},
	"kulmat_ylos": {"eyebrows-left-up": 1.0, "eyebrows-right-up": 1.0},
	"kulmat_sisa": {"eyebrows-left-inner-up": 1.0, "eyebrows-right-inner-up": 1.0},
	"kulmat_ulko": {"eyebrows-left-extern-up": 1.0, "eyebrows-right-extern-up": 1.0},
	"suu_auki": {"mouth-open": 1.0},
	"hymy": {"mouth-corner-puller": 1.0},
	"suu_alas": {"mouth-depression": 1.0},
	"suu_ylos": {"mouth-elevation": 1.0},
	"suu_leve": {"mouth-retraction": 1.0},
	"suu_irvi": {"mouth-upward-retraction": 1.0},
	"suu_torvi": {"mouth-pursing": 1.0},
	"suu_rako": {"mouth-parling": 1.0},
	"suu_tiukka": {"mouth-compression": 1.0},
	"huulet_auki": {"mouth-part-later": 1.0},
	"nena": {"nose-left-elevation": 1.0, "nose-right-elevation": 1.0},
}

## Ilme = kanavien painot. Liioiteltu tarkoituksella: kasvot ovat ruudulla pienet.
const ILMEET := {
	"neutraali": {},
	"hymy": {"hymy": 0.85, "silmat_viiru": 0.35, "kulmat_ylos": 0.15},
	# suu_ylos ja suu_rako nostavat ylähuulen ylähampaiden edestä: pelkkä hymy + suu_auki näyttää vain alahampaat.
	# Ei suu_irviä hymyn kanssa: yhdessä ne vetävät miehillä suupieleen tumman viivan (avoimet-viat.md, Kasvojen ilmeet).
	"nauru": {"hymy": 1.0, "suu_auki": 0.42, "suu_ylos": 0.8, "suu_rako": 0.5, "silmat_viiru": 0.7, "kulmat_ylos": 0.3},
	"vihainen": {"kulmat_alas": 1.0, "silmat_viiru": 0.45, "suu_tiukka": 0.7, "suu_alas": 0.5, "nena": 0.7},
	"yllattynyt": {"kulmat_ylos": 1.0, "kulmat_ulko": 0.5, "silmat_auki": 1.0, "suu_auki": 0.45, "suu_torvi": 0.25},
	"surullinen": {"kulmat_sisa": 1.0, "suu_alas": 0.9, "silmat_viiru": 0.2, "silma_v": 0.15, "silma_o": 0.15},
	# hampaat yhteen purtuina: huulet raollaan (huulet_auki), leuka lähes kiinni
	"tuska": {"kulmat_alas": 0.8, "kulmat_sisa": 0.7, "silma_v": 0.85, "silma_o": 0.85, "suu_auki": 0.25, "suu_leve": 1.0,
		"nena": 0.9, "huulet_auki": 0.5},
	"epaluulo": {"kulmat_alas": 0.6, "kulmat_ulko": 0.5, "silmat_viiru": 0.8, "suu_tiukka": 0.4, "suu_ylos": 0.3},
	# Titty Twisterin tanssija (Tiffany): lavan ja kabinetin ilmeet (kaarmetanssi.gd, kabinetti_show.gd).
	# viettelevä: luomet puoliksi alhaalla, kulmat koholla, huulet raollaan ja suupielissä hymy
	"vietteleva": {"silmat_viiru": 0.55, "silma_v": 0.2, "silma_o": 0.2, "kulmat_ylos": 0.35, "kulmat_ulko": 0.3, "hymy": 0.45,
		"huulet_auki": 0.3, "suu_torvi": 0.15},
	"silmanisku": {"silma_v": 1.0, "silmat_viiru": 0.3, "hymy": 0.75, "kulmat_ulko": 0.4, "suu_irvi": 0.2},
	"pusu": {"suu_torvi": 1.0, "silma_v": 0.8, "silma_o": 0.8, "kulmat_ylos": 0.3},
	# kuristus: silmät selällään, kulmat hädässä ylös ja sisään, suu auki haukkoen
	"kauhu": {"silmat_auki": 1.0, "kulmat_sisa": 0.9, "kulmat_ylos": 0.6, "suu_auki": 0.55, "huulet_auki": 0.6, "suu_leve": 0.4},
	"helpotus": {"kulmat_sisa": 0.6, "hymy": 0.55, "silma_v": 0.45, "silma_o": 0.45, "suu_rako": 0.3},
}

const SUUN_KANAVAT := ["suu_auki", "hymy", "suu_alas", "suu_ylos", "suu_leve", "suu_irvi", "suu_torvi", "suu_rako", "huulet_auki"]

const Lukko := preload("res://scripts/lukko.gd")
const Katse := preload("res://scripts/katse.gd")
## Välimuistit ovat yhteisiä pääsäikeelle ja taustarakennuksen säikeelle (taustarakennus.gd: Vaalan ja Kajaanin hahmot,
## joilla on kasvot, rakennetaan siellä): sanakirjoja käsitellään vain Lukon kautta (lukko.gd, V-188).
static var _data := {}  # "d" -> ilmedata (_lataa)
static var _lahteet := {}  # rakennetun ilmeverkon id -> lähdeverkko (välimuisti pitää molemmat elossa)
static var _valimuisti := {}  # avain (lähdeverkon id) -> {mesh, src, ...}: vahva viite, kokeilussa ei vapauteta

## Kuplan ja puhujan suurin väli vaakasuunnassa (m): kupla on puhujan pään yllä, ja sitä lähin hahmo on puhuja.
const KUPLA_SADE := 1.0
const DINGO := ["dingo1", "dingo2", "dingo3", "dingo4"]  # siitari_interior.gd _band
## Keskustelut, joissa jokaisessa puhutussa rivissä on puhujan nimi: rivi ilman nimeä on kerrontaa ("Tiina puhaltaa
## kahviin"), eikä se liikuta kenenkään suuta.
const NIMETYT := ["hyvastit"]
## Repliikin "Nimi: " -etuliitteen nimi (pienin kirjaimin) -> kasvojen tunnus tai tunnukset (sama etunimi usealla hahmolla:
## se, joka on ruudulla; usean joukosta lähin). Moniosaisesta nimestä kokeillaan myös viimeinen sana ja väliviivan osat
## ("Alokas Kemppainen", "Kirppis-Aili", "Hilma-mummo"), ks. tunnukset.
const NIMET := {
	"santtu": "santtu", "helena": "helena", "sinikka": "sinikka", "kalle": "kalle", "korpi-kalle": "kalle",
	"tero": ["tero", "hevari_tero"], "hevari-tero": "hevari_tero", "timo": "sivikki_timo", "sivikki-timo": "sivikki_timo",
	"pentti": "pentti", "arto": "arto", "pekka": "pekka", "roivainen": "roivainen", "janttu": "janttu", "eila": "eila",
	"toivo": "toivo", "maire": "maire", "marjatta": "marjatta", "dingo": DINGO, "aarne": "aarne",
	"raimo": ["raimo", "vero_raimo"], "sulo": "sulo", "pannu-sulo": "sulo", "katja": "katja", "sari": "sari", "reiska": "reiska",
	"sepi": "sepi", "kake": "kake", "jani": ["jani", "tunturi_jani"], "tunturi-jani": "tunturi_jani", "tiina-mari": "tiina_mari",
	"jere": "jere", "reijo": ["reijo", "perho_reijo"], "masa": "masa", "pertza": "pertza", "make": ["make_amis", "make_rumpali"], "jipe": "jipe",
	"raija": "raija", "pete": ["pete", "pakoputki_pete"], "pakoputki-pete": "pakoputki_pete", "jonna": "jonna", "kimmo": "kimmo",
	"aili": "aili", "hilma": ["hilma", "hilma_teatteri"], "hilkka": "hilkka", "jarno": "jarno", "tiina": "tiina", "jussi": "jussi",
	"kemppainen": "kemppainen", "pöllänen": "pollanen", "kauko": "kauko", "aune": "aune", "heikkinen": "heikkinen", "joni": "joni",
	"esa": "esa", "minttu": "minttu", "matti": "matti", "lönnrot": "lonnrot", "huotari": "huotari", "pasanen": "pasanen",
	"korhonen": "korhonen", "kyllönen": "kyllonen", "isäntä": "isanta_kaisua", "emäntä": "emanta_kaisua", "tiffany": "tiffany"}
## Keskusteluavain (main.gd TALKERS) -> kasvojen tunnus tai tunnukset (ryhmässä rivi, jossa ei ole nimeä, kuuluu rivin
## mukaan jollekin paikalla olevista, ks. keskustelija). Tarvitaan, kun keskusteluikkuna avataan ilman hahmoa (sisätilan tiski, tutka) tai hahmoja on monta.
const PUHUJAT := {
	"santtu": "santtu", "santtu_avaimet": "santtu", "sinikka": "sinikka", "siitari_sinikka": "sinikka", "helena": "helena",
	"kalle": "kalle", "kalle_rosvo": "kalle", "arto": "arto", "pekka": "pekka", "tero": "tero", "pentti": "pentti",
	"roivainen": "roivainen", "poliisi": "roivainen", "janttu": "janttu", "kauppa_auto": "eila", "marjaostaja": "toivo",
	"kirjastoauto": "maire", "vastaanotto": "marjatta", "dingo": DINGO, "kouluttaja": "raija", "bandi": "pete",
	"make": "make_rumpali", "videokimmo": "kimmo", "kirppisaili": "aili", "hilma": "hilma", "teinit": ["jani", "tiina_mari"],
	"reiska": "reiska", "reiska_laituri": "reiska", "sepi": "sepi", "amis_masa": "masa", "amis_pertza": "pertza",
	"amis_make": "make_amis", "amis_jipe": "jipe", "pilluralli": "jarno", "hyvastit": ["tiina", "jussi"], "runoviikko": "hilkka",
	"lomamies": "kemppainen", "kolmio_vaala": ["hevari_tero", "sivikki_timo"], "tyonjohtaja": "pollanen",
	"mopopojat": ["tunturi_jani", "pakoputki_pete"], "vahtimestari": "reijo", "isanta_kaisua": "isanta_kaisua",
	"emanta_kaisua": "emanta_kaisua", "tuparit": ["joni", "esa"], "golf_joni": "joni", "golf_esa": "esa"}
const RYHMA := "hahmot_3d"  # kaikki hahmot (character.gd setup), myös ne, joilla ei ole kasvoja: kuplan lähimmän haku
const HETKI_HANTA := 0.8  # repliikin ilme jää näin pitkäksi aikaa puheen jälkeen (s)
## Animaatio kertoo tapahtuman: [nimen alku, ilme, voima]. Osuma ja kaatuminen = tuska, lyönti = vihainen, tanssi = hymy.
## Alin kerros: perusilme (aseta) ja hetkellinen ilme (hetki, repliikin sävy) peittävät sen.
const ANIM_ILMEET := [["Hit_", "tuska", 1.0], ["Death", "tuska", 1.0], ["Punch", "vihainen", 0.7], ["Dance", "hymy", 0.6]]

static var _elavat: Array = []  # kaikki kasvot (päähahmoja on kerralla muutama): puhujan haku
static var _kytketty := false

var ch: Node3D
var kuka := ""  # hahmon tunnus (look.kuka, esim. "santtu"): sama kuin repliikkien ääniryhmä, jos hahmolla on oma
var rapsytys := true
var katse := Katse.new()  # silmien suunta (katse.gd)
var nopeus := 10.0  # ilmeen vaihtumisen nopeus (1/s)
var puhe_t := 0.0  # puhetta jäljellä (s): suu liikkuu
var _mis: Array = []  # [MeshInstance3D, kartta kanava -> muotoavain]
var _runko: MeshInstance3D
var _verkko: Mesh  # rungolle asetettu ilmeverkko: jos runko saa muun verkon (asu, restyle), ilmeet rakennetaan uudelleen
var _suu: MeshInstance3D
var _nyt := PackedFloat32Array()
var _kohde := PackedFloat32Array()
var _rapsy := 0.0
var _rapsy_odotus := 2.0
var _rapsy_vaihe := -1.0
var _puhe_vaihe := 0.0
var _hetki_w := PackedFloat32Array()  # hetkellinen ilme (hetki): peittää perusilmeen (aseta), kunnes _hetki_t loppuu
var _hetki_t := 0.0
var _sanottu := ""  # viimeksi sanottu repliikki (sama repliikki kahdesta lähteestä ei aloita puhetta alusta)
var _kupla := ""  # ruudulle piirretyn kuplan teksti (sano_hahmo)
var _aani := false  # repliikillä on äänitiedosto: suun avaus seuraa sen voimakkuutta (Sfx.puhe_taso)
var _aani_t := 0.0
var _aani_max := 0.0
var _taso := 0.0
var _viety := PackedFloat32Array()  # kasvoille viimeksi viedyt painot (ilme + räpytys + puhe), ks. arvo
var _anim := ""  # hahmon animaatio viime ruudulla (character.gd _current)
var _anim_w := PackedFloat32Array()  # animaation ilme (ANIM_ILMEET) tai tyhjä


func _enter_tree() -> void:
	if not self in _elavat:
		_elavat.append(self)
	_kytke()


func _exit_tree() -> void:
	_elavat.erase(self)


static func _sfx() -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("Sfx") if ml != null else null


## Kuuntelee pelin puhetta (audio.gd puhe_alkoi). Staattisesta funktiosta, ettei kytkentä kuole ensimmäisen hahmon mukana.
static func _kytke() -> void:
	if _kytketty:
		return
	var sfx := _sfx()
	if sfx == null or not sfx.has_signal("puhe_alkoi"):
		return
	_kytketty = true
	sfx.connect("puhe_alkoi", func(ryhma: String, teksti: String, kesto: float, puhuja: Variant) -> void:
		var ilm := etsi(ryhma, puhuja)
		if ilm != null:
			# Äänitiedostoja soi yksi kerrallaan: edellisen puhujan ääni katkesi tähän.
			if kesto > 0.0:
				for e in _elavat:
					if e != ilm and is_instance_valid(e) and e._aani:
						e.puhe_t = 0.0
			ilm.sano(teksti, kesto))
	sfx.connect("puhe_katkesi", func(puhuja: Variant) -> void:
		var ilm := etsi("", puhuja) if puhuja is Node else null
		if ilm != null:
			ilm.vaikene())


## Kasvot, joille repliikki kuuluu, tai null. Järjestys:
## 1) puhuja on solmu (keskusteluikkunan hahmo tai sen kääre): sen kasvot, tai ei kenenkään.
## 2) puhuja on paikka (puhekuplan paikka): kuplaa lähin hahmo kaikista hahmoista (ryhmä RYHMA) puhuu. Jos sillä ei ole
##    kasvoja, ei kukaan: kasvottoman repliikki ei liikuta vieressä seisovan suuta. Paikka ennen ääniryhmää, koska
##    ääniryhmää lainataan muillekin hahmoille (villager.gd voice "pekka" Hevari-Terolla).
## 3) ryhma on hahmon tunnus ("santtu", "helena", "pelaaja", "pekka"; "muu" ei kerro puhujaa) tai puhuja on repliikin
##    etuliitteen nimi ("Santtu", NIMET): se hahmo. Samaa tunnusta voi olla ruudulla kaksi (välianimaation kopio):
##    kameraa lähin.
static func etsi(ryhma: String, puhuja: Variant = null) -> Node:
	var elavat := _nakyvat()
	if elavat.is_empty():
		return null
	if puhuja is Node:
		if not is_instance_valid(puhuja):
			return null
		var oma := (puhuja as Node).get_node_or_null("Ilmeet")
		if oma != null:
			return oma
		var alla: Array = elavat.filter(func(e: Node) -> bool: return (puhuja as Node).is_ancestor_of(e.ch))
		return alla[0] if alla.size() == 1 else null
	if puhuja is Vector3:
		var c := _lahin_hahmo(puhuja)
		if c != null:
			return c.get_node_or_null("Ilmeet")
	var tunn: Array = [ryhma] if ryhma != "muu" and ryhma != "" else []
	if tunn.is_empty() and puhuja is String:
		tunn = tunnukset(String(puhuja))
	return _lahin(elavat, tunn, puhuja if puhuja is Vector3 else null)


## Kasvot, joiden hahmo on puussa ja näkyvissä.
static func _nakyvat() -> Array:
	var out: Array = []
	for e in _elavat:
		if is_instance_valid(e) and e.is_inside_tree() and is_instance_valid(e.ch) and (e.ch as Node3D).is_visible_in_tree():
			out.append(e)
	return out


## Nimen (repliikin etuliite, "Alokas Kemppainen") kasvojen tunnukset tai tyhjä: koko nimi, viimeinen sana ja
## väliviivan osat (NIMET).
static func tunnukset(nimi: String) -> Array:
	var n := nimi.strip_edges().to_lower()
	var osat: Array = [n]
	if n.contains(" "):
		osat.append(n.get_slice(" ", n.get_slice_count(" ") - 1))
	for o: String in osat.duplicate():
		if o.contains("-"):
			osat.append_array(Array(o.split("-", false)))
	for o: String in osat:
		if NIMET.has(o):
			return _lista(NIMET[o])
	return []


static func _lista(v: Variant) -> Array:
	return v if v is Array else ([] if String(v) == "" else [v])


## Joukon kasvoista se, jonka tunnus on listassa: listan aiempi tunnus ensin, samoista lähin paikkaa mista (paikka tai
## hahmo; null = kamera). null, jos kukaan ei käy.
static func _lahin(joukko: Array, tunn: Array, mista: Variant) -> Node:
	if tunn.is_empty():
		return null
	var p0 := Vector3.ZERO
	var on_p := false
	if mista is Vector3:
		p0 = mista
		on_p = true
	elif mista is Node3D and is_instance_valid(mista) and (mista as Node3D).is_inside_tree():
		p0 = (mista as Node3D).global_position
		on_p = true
	var paras: Node = null
	var paras_i := 1 << 20
	var paras_d := INF
	for e: Node in joukko:
		var i := tunn.find(e.kuka)
		if i < 0:
			continue
		if not on_p:
			var cam := e.get_viewport().get_camera_3d()
			p0 = cam.global_position if cam != null else Vector3.ZERO
			on_p = true
		var d: float = p0.distance_to(e.paa())
		if i < paras_i or (i == paras_i and d < paras_d):
			paras = e
			paras_i = i
			paras_d = d
	return paras


## Repliikin "Nimi: " -etuliitteen nimi tai tyhjä (sama raja kuin audio.gd _voice_target: enintään 24 merkkiä).
static func etuliite(teksti: String) -> String:
	var t := teksti.strip_edges()
	var i := t.find(": ")
	return t.substr(0, i) if i > 0 and i <= 24 else ""


## Keskusteluikkunan repliikin puhuja (dialogue_box.gd): hahmo, jonka kasvot puhuvat, tai solmu sellaisenaan (ei kasvoja).
## Järjestys: repliikin "Nimi: " -etuliite (NIMET; ensin solmun alta, sitten kaikista), solmun ainoat kasvot,
## keskusteluavaimen hahmo (PUHUJAT; ryhmästä puhuja vaihtuu rivin mukaan, sama rivi aina samalle). null = kerrontaa. Pelaajan kasvot eivät kelpaa: ikkunan repliikit ovat toisen hahmon.
static func keskustelija(avain: String, solmu: Node, teksti: String) -> Node:
	var elavat: Array = _nakyvat().filter(func(e: Node) -> bool: return e.kuka != "pelaaja")
	if elavat.is_empty():
		return solmu
	var alla: Array = []
	if solmu != null:
		alla = elavat.filter(func(e: Node) -> bool: return e.ch == solmu or solmu.is_ancestor_of(e.ch))
	for rivi in teksti.split("\n", false):  # nimi voi olla vasta kerrontarivin jälkeen
		var nimi := etuliite(rivi)
		if nimi != "":
			var tn := tunnukset(nimi)
			var n := _lahin(alla, tn, solmu)
			if n == null:
				n = _lahin(elavat, tn, solmu)
			if n != null:
				return n.ch
	if avain in NIMETYT:
		return null
	if alla.size() == 1:
		return alla[0].ch
	var joukko: Array = alla if not alla.is_empty() else elavat
	var tunn := _lista(PUHUJAT.get(avain, ""))
	if tunn.size() > 1:
		var paikalla: Array = tunn.filter(func(id: String) -> bool: return joukko.any(func(e: Node) -> bool: return e.kuka == id))
		if not paikalla.is_empty():
			tunn = [paikalla[absi(teksti.strip_edges().hash()) % paikalla.size()]]
	var k := _lahin(joukko, tunn, solmu)
	return k.ch if k != null else solmu


## HUD-viesti (main.gd _show_message), jossa nimetty hahmo puhuu ('Reijo: "Ei se mitään."'): jos hahmo on ruudulla ja
## sillä on kasvot, suu liikkuu ja ilme tulee repliikistä. Muut viestit eivät tee mitään.
static func viesti(teksti: String) -> void:
	var nimi := etuliite(teksti)
	if nimi == "":
		return
	var tn := tunnukset(nimi)
	if tn.is_empty():
		return
	var e := _lahin(_nakyvat(), tn, null)
	if e != null:
		e.sano(teksti.strip_edges().substr(nimi.length() + 2).replace("\"", "").strip_edges())


## Kuplaa lähin näkyvä hahmo (vaakaetäisyys kuplasta hahmon juureen tai päähän, enintään KUPLA_SADE) tai null.
static func _lahin_hahmo(p: Vector3) -> Node3D:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var paras: Node3D = null
	var d0 := KUPLA_SADE
	for n in tree.get_nodes_in_group(RYHMA):
		var c := n as Node3D
		if c == null or not c.is_visible_in_tree():
			continue
		var o := c.global_position
		if p.y < o.y - 0.5 or p.y > o.y + 4.5:
			continue
		var d := Vector2(o.x - p.x, o.z - p.z).length()
		if d < d0 + 2.0 and c.get("skeleton") != null and c.has_method("bone_position"):
			var paa: Vector3 = c.to_global(c.call("bone_position", "Head"))
			d = minf(d, Vector2(paa.x - p.x, paa.z - p.z).length())
		if d < d0:
			d0 = d
			paras = c
	return paras


## Hahmon pään paikka maailmassa.
func paa() -> Vector3:
	if ch.has_method("bone_position"):
		return ch.to_global(ch.call("bone_position", "Head"))
	return ch.global_position + Vector3(0, 1.6, 0)


static var _re_sanat: RegEx
static var _re_nauru: RegEx
static var _re_kipu: RegEx


## Repliikin sävy tekstistä: [ilme, voima] tai tyhjä (neutraali). Varovainen: vain selvät merkit kokonaisina sanoina
## (nauru, kipu, kirosana huudahduksena, hämmästys, pahoittelu, epäily, kiitos, tervehdys), jotta väärä ilme on
## harvinaisempi kuin puuttuva. Kirosana ilman huutomerkkiä lopussa on pelin puheessa tavallista ("Terve terve, saatana."),
## eikä tee kasvoista vihaisia.
static func tunne(teksti: String) -> Array:
	if _re_sanat == null:
		_re_sanat = RegEx.create_from_string("[^a-zåäö0-9]+")
		# haha, hahaa, hahhah, hehe, hihi (sama vokaali: "hiha" ei ole naurua) tai yksittäinen hah, heh, hih, kjeh
		_re_nauru = RegEx.create_from_string(" ((hah?){2,}a*|(heh?){2,}e*|(hih?){2,}i*|(höh?){2,}ö*|(häh?){2,}ä*|hah|heh|hih|kjeh[a-z]*) ")
		_re_kipu = RegEx.create_from_string(" (auts[a-z]*|aih|aijai[a-z]*|auh|aii+|ai ai) ")
	var t := teksti.to_lower().strip_edges()
	var s := " " + _re_sanat.sub(t, " ", true).strip_edges() + " "  # " sana " löytyy vain kokonaisena sanana
	var on := func(lista: Array) -> bool:
		for w: String in lista:
			if s.contains(w):
				return true
		return false
	if _re_nauru.search(s) != null:
		return ["nauru", 0.9]
	if _re_kipu.search(s) != null or (s.contains(" sattuu ") and t.contains("!")):
		return ["tuska", 0.9]
	if t.ends_with("!") and on.call([" perkele", " saatana", " helvet", " jumalaut", " vittu", " paska"]):
		return ["vihainen", 0.7]
	if t.contains("!") and on.call([" painu ", " häivy ", " turpa kiinni ", " nyt riittää ", " lopeta ", " hiljaa "]):
		return ["vihainen", 0.9]
	if t.contains("?!") or t.contains("!?") or t.contains("mitä?") or on.call([" mitä ihmettä ", " mitäh ", " häh ", " täh ",
			" oho ", " ohoh ", " ohhoh ", " jopas ", " ei voi olla totta ", " herranjestas ", " herranen aika ", " hyvänen aika ",
			" ihanko totta ", " ei oo totta "]):
		return ["yllattynyt", 0.85]
	if on.call([" voi ei ", " ikävä kyllä ", " harmi ", " valitettavasti ", " pahoittelen ", " otan osaa ", " itkettää ",
			" on ikävä "]) or (s.contains(" anteeksi ") and not on.call([" anta", " anno", " anna"])):
		return ["surullinen", 0.85]
	if on.call([" jaa a ", " enpä tiedä ", " epäilen ", " tuskin ", " vai niin ", " en usko ", " höpö"]):
		return ["epaluulo", 0.9]
	if t.contains("hyvä!") or on.call([" kiitos", " kiitti", " hienoa ", " hyvä juttu ", " hyvin tehty ", " hyvin meni ", " mahtava",
			" loistava", " tervetuloa ", " onnea ", " onneksi olkoon ", " mukava ", " kiva ", " ihana"]):
		return ["hymy", 0.8]
	for g: String in ["terve", "moro", "morjens", "hei", "huomenta", "päivää", "iltaa", "no terve", "no moro", "no hei"]:
		if s.begins_with(" " + g + " "):
			return ["hymy", 0.55]  # tervehdys: pieni hymy
	return []


## Äänettömän repliikin puheaika tekstin pituudesta (noin 16 merkkiä sekunnissa): lyhyempi kuin kuplan näkymisaika
## (bubble.gd _min_aika), joten suu ehtii pysähtyä ennen kuin kupla poistuu.
static func puheaika(teksti: String) -> float:
	return clampf(0.35 + 0.062 * teksti.length(), 0.7, 7.0)


## Ruudulle piirretty kupla (ilta_room.gd bubble ja muut, jotka eivät kulje Sfx.speak:n kautta): kutsutaan joka ruudulla
## kuplan tekstillä, tyhjällä kun kuplaa ei ole. Puhe alkaa, kun teksti vaihtuu.
static func sano_hahmo(c: Node, teksti: String) -> void:
	if c == null or not is_instance_valid(c):
		return
	var ilm := c.get_node_or_null("Ilmeet")
	if ilm == null or ilm._kupla == teksti:
		return
	ilm._kupla = teksti
	if teksti.length() >= 3 and not teksti.begins_with("*"):
		ilm.sano(teksti)


## Minipelin oma kupla, joka asetetaan kerran (_say(hahmo, teksti)): hahmo sanoo repliikin heti. Ei tee mitään, jos
## hahmolla ei ole kasvoja tai teksti on äänitehoste (*pirr*).
static func repliikki(c: Node, teksti: String) -> void:
	if c == null or not is_instance_valid(c):
		return
	var ilm := c.get_node_or_null("Ilmeet")
	if ilm != null and teksti.length() >= 3 and not teksti.begins_with("*"):
		ilm.sano(teksti)


## Lisää hahmolle ilmeet (tai palauttaa aiemmin lisätyn). null, jos hahmo ei ole MPFB-hahmo.
static func liita(c: Node3D) -> Node:
	var vanha := c.get_node_or_null("Ilmeet")
	if vanha != null:
		return vanha
	if c.get("body_mi") == null or String(c.get("_mpfb_kind")) == "":
		return null
	var n: Node = (load("res://scripts/ilmeet.gd") as GDScript).new()
	n.name = "Ilmeet"
	n.set("ch", c)
	c.add_child(n)
	n.call("_alusta")
	return n


static func kanavat() -> Array:
	return KANAVAT.keys()


## Ilme nimellä (ILMEET) tai omilla painoilla ({kanava: paino}). voima skaalaa, heti = ilman liukumaa.
func aseta(ilme: Variant, voima := 1.0, heti := false) -> void:
	var w: Dictionary = ILMEET.get(ilme, {}) if ilme is String else ilme
	if ilme is String and not ILMEET.has(ilme):
		push_warning("Ilmeet: tuntematon ilme " + String(ilme))
	var nimet := KANAVAT.keys()
	for i in nimet.size():
		_kohde[i] = float(w.get(nimet[i], 0.0)) * voima
	if heti:
		_nyt = _kohde.duplicate()
		_vie()


## Suu liikkuu puheen tahtiin näin monta sekuntia (ilman ääntä: tavutahti 4–6 /s).
func puhu(sekuntia: float) -> void:
	puhe_t = maxf(puhe_t, sekuntia)
	_aani = false


## Hahmo sanoo repliikin: suu liikkuu sen keston (äänitiedoston pituus, tai jos ääntä ei ole, tekstin pituudesta) ja
## kasvoille tulee repliikin sävy (tunne). Kutsutaan itsestään, kun peli puhuu (Sfx.puhe_alkoi).
func sano(teksti: String, kesto := 0.0) -> void:
	if teksti == _sanottu and puhe_t > 0.0:
		return
	_sanottu = teksti
	_aani = kesto > 0.0
	_aani_t = 0.0
	_aani_max = 0.0
	_taso = 0.0
	puhe_t = kesto if _aani else puheaika(teksti)
	var t := tunne(teksti)
	if not t.is_empty():
		hetki(t[0], puhe_t + HETKI_HANTA, t[1])


## Kanavan paino kasvoilla juuri nyt (ilme, räpytys ja puhe yhdessä), 0..1. Testeille ja pelin logiikalle.
func arvo(kanava: String) -> float:
	var i := KANAVAT.keys().find(kanava)
	return _viety[i] if i >= 0 and i < _viety.size() else 0.0


## Puhe katkeaa kesken (keskusteluikkuna suljettiin): suu pysähtyy ja repliikin ilme haihtuu.
func vaikene() -> void:
	puhe_t = 0.0
	_hetki_t = minf(_hetki_t, 0.4)
	_sanottu = ""


## Hetkellinen ilme (nimi tai painot kuten aseta): peittää perusilmeen näin monta sekuntia ja palaa sitten siihen.
## Tapahtumille: osuma (tuska), säikähdys (yllattynyt), voitto (hymy).
func hetki(ilme: Variant, sekuntia: float, voima := 1.0) -> void:
	var w: Dictionary = ILMEET.get(ilme, {}) if ilme is String else ilme
	if ilme is String and not ILMEET.has(ilme):
		push_warning("Ilmeet: tuntematon ilme " + String(ilme))
	_hetki_w = _painot(w, voima)
	_hetki_t = sekuntia


static func _painot(w: Dictionary, voima: float) -> PackedFloat32Array:
	var nimet := KANAVAT.keys()
	var out := PackedFloat32Array()
	out.resize(nimet.size())
	for i in nimet.size():
		out[i] = float(w.get(nimet[i], 0.0)) * voima
	return out


func _alusta() -> void:
	_mis.clear()
	_suu = null
	_runko = ch.get("body_mi")
	katse.liita(ch.get("skeleton"))
	var n := KANAVAT.size()
	if _nyt.size() != n:
		_nyt.resize(n)
		_kohde.resize(n)
	_verkko = _runko.mesh if _runko != null else null  # myös epäonnistuessa: _process ei yritä joka ruutu uudelleen
	if _runko == null or not (_runko.mesh is ArrayMesh):
		return
	var r := _rungon_verkko(_lahde(_runko.mesh as ArrayMesh))
	if r.is_empty():
		return
	_runko.mesh = r.mesh
	_verkko = r.mesh
	_lisaa(_runko)
	var sk := _runko.get_parent() as Skeleton3D
	if sk != null and r.get("suu") != null:
		var vanha := sk.get_node_or_null("IlmeSuu")
		if vanha != null:
			sk.remove_child(vanha)
			vanha.queue_free()
		var luu := sk.find_bone("Head")
		if luu < 0:
			luu = sk.find_bone("head")
		if luu >= 0:
			var ba := BoneAttachment3D.new()
			ba.name = "IlmeSuu"
			sk.add_child(ba)
			ba.bone_idx = luu
			var suu := MeshInstance3D.new()
			suu.name = "Hampaat"
			suu.mesh = r.suu
			suu.transform = sk.get_bone_global_rest(luu).affine_inverse() * _runko.transform
			suu.layers = _runko.layers
			suu.visibility_range_end = 12.0  # hampaat eivät erotu kauempaa
			ba.add_child(suu)
			_lisaa(suu)
			_suu = suu
	for mi in _runko.get_parent().get_children():
		if not (mi is MeshInstance3D) or mi == _runko or not (mi as MeshInstance3D).visible:
			continue  # BoneAttachment3D (IlmeSuu) ei ole MeshInstance3D
		var nm := String(mi.name).to_lower()
		if nm.contains("eyebrow") or nm.contains("eyelashes"):
			var m := _lisan_verkko(_lahde((mi as MeshInstance3D).mesh as ArrayMesh), _runko.transform.affine_inverse() * (mi as MeshInstance3D).transform, r)
			if m != null:
				(mi as MeshInstance3D).mesh = m
				_lisaa(mi as MeshInstance3D)
		elif nm.begins_with("parta"):
			var m := _parran_verkko(_lahde((mi as MeshInstance3D).mesh as ArrayMesh), r)
			if m != null:
				(mi as MeshInstance3D).mesh = m
				_lisaa(mi as MeshInstance3D)
	_vie()


## Hahmo katsoo tätä (hahmo, muu solmu tai paikka maailmassa), kunnes kutsutaan null: silloin se valitsee itse.
func katso(kohde: Variant) -> void:
	katse.kohde = kohde


func _kaikki_hahmot() -> Array:
	return get_tree().get_nodes_in_group(RYHMA)


static func _puhuvat() -> Array:
	var out: Array = []
	for e in _elavat:
		if is_instance_valid(e) and e.puhe_t > 0.0:
			out.append(e.ch)
	return out


## Hahmolle lisättiin tai siltä poistettiin osa, joka seuraa kasvoja (mpfb_parta.gd hahmolle).
func uudet_osat() -> void:
	if _runko != null:
		_alusta()


## Ilmeverkon lähdeverkko (tai verkko itse, jos se ei ole tämän skriptin rakentama): uudelleenrakennus ei kasaa
## muotoavaimia muotoavainten päälle, ja takaisin vaihdettu ilmeverkko löytyy välimuistista. Tieto on taulussa eikä
## verkon metatiedoissa, koska verkon kopioijat (amatoori_asu.gd _inset_body) kopioivat metatiedot kopioon.
static func _lahde(m: ArrayMesh) -> ArrayMesh:
	if m == null:
		return m
	var l: Variant = Lukko.hae(_lahteet, m.get_instance_id())
	return l if l != null else m


## Verkko ohjattavaksi: kartta kanavan indeksistä verkon muotoavaimeen (-1 = kanava ei liikuta tätä verkkoa).
func _lisaa(mi: MeshInstance3D) -> void:
	var nimet := KANAVAT.keys()
	var kartta := PackedInt32Array()
	kartta.resize(nimet.size())
	kartta.fill(-1)
	for j in mi.mesh.get_blend_shape_count():
		var i := nimet.find(String(mi.mesh.get_blend_shape_name(j)))
		if i >= 0:
			kartta[i] = j
	_mis.append([mi, kartta])


func _process(delta: float) -> void:
	if ch == null:
		return
	var runko: MeshInstance3D = ch.get("body_mi")
	if runko != _runko or (runko != null and runko.mesh != _verkko and runko.mesh is ArrayMesh):
		_alusta()  # restyle vaihtoi mallin tai asu (amatoori_asu.gd) rungon verkon
	var k := 1.0 - exp(-nopeus * delta)
	var hetki_on := _hetki_t > 0.0 and _hetki_w.size() == _nyt.size()
	if _hetki_t > 0.0:
		_hetki_t -= delta
	var anim := String(ch.get("_current")) if "_current" in ch else ""
	if anim != _anim:
		_anim = anim
		_anim_w = PackedFloat32Array()
		for a: Array in ANIM_ILMEET:
			if anim.begins_with(a[0]):
				_anim_w = _painot(ILMEET[a[1]], a[2])
				break
	var pohja := _kohde
	if _anim_w.size() == _nyt.size() and not hetki_on:
		var tyhja := true
		for v in _kohde:
			if v != 0.0:
				tyhja = false
				break
		if tyhja:
			pohja = _anim_w
	for i in _nyt.size():
		_nyt[i] = lerpf(_nyt[i], _hetki_w[i] if hetki_on else pohja[i], k)
	katse.paivita(ch, delta, _kaikki_hahmot, _puhuvat)
	if rapsytys:
		if _rapsy_vaihe < 0.0:
			_rapsy_odotus -= delta
			if katse.hyppy and _rapsy_odotus < 2.5 and randf() < 0.5:
				_rapsy_odotus = 0.0  # iso katseen siirto: silmät räpäytetään samalla
			if _rapsy_odotus <= 0.0:
				_rapsy_vaihe = 0.0
		else:
			_rapsy_vaihe += delta
			# kiinni 0,07 s, kiinni pysyy 0,04 s, auki 0,13 s
			_rapsy = clampf(_rapsy_vaihe / 0.07, 0.0, 1.0) if _rapsy_vaihe < 0.11 else clampf(1.0 - (_rapsy_vaihe - 0.11) / 0.13, 0.0, 1.0)
			if _rapsy_vaihe >= 0.24:
				_rapsy_vaihe = -1.0
				_rapsy = 0.0
				_rapsy_odotus = randf_range(2.2, 5.5)
	else:
		_rapsy = 0.0
	if puhe_t > 0.0:
		puhe_t -= delta
		_puhe_vaihe += delta
		if _aani:
			_aani_t += delta
			var sfx := _sfx()
			if sfx == null or not sfx.call("puhe_soi"):
				if _aani_t > 0.25:
					puhe_t = 0.0  # ääni loppui tai se katkaistiin (Sfx.stop_speech)
			else:
				var taso: float = sfx.call("puhe_taso")
				_aani_max = maxf(_aani_max, taso)
				_taso = lerpf(_taso, taso, 1.0 - exp(-30.0 * delta))
	_vie()


func _vie() -> void:
	var nimet := KANAVAT.keys()
	var w := _nyt.duplicate()
	var iv := nimet.find("silma_v")
	var io := nimet.find("silma_o")
	var luomi := maxf(_rapsy, clampf(-katse.suunta.y * 0.9, 0.0, 0.3))  # yläluomi seuraa alas katsovaa silmää
	w[iv] = maxf(w[iv], luomi)
	w[io] = maxf(w[io], luomi)
	if puhe_t > 0.0:
		# tavut: nopea avaus ja sulku, jonka korkeus vaihtelee hitaammin; välillä leveä, välillä suppu
		var a := (0.5 + 0.5 * sin(_puhe_vaihe * 31.0)) * (0.55 + 0.45 * sin(_puhe_vaihe * 7.3 + 1.0))
		var muoto := 1.0
		var pohja := 0.06
		# Äänitiedosto: avaus seuraa äänen voimakkuutta, tauolla suu on kiinni. Jos taso pysyy nollassa (äänilaite ei
		# miksaa: testit, mykistetty selain), jatketaan omalla tahdilla.
		if _aani and (_aani_t < 0.3 or _aani_max > 0.02):
			a = _taso * (0.85 + 0.15 * sin(_puhe_vaihe * 23.0)) * 1.35
			muoto = clampf(_taso * 2.5, 0.0, 1.0)
			pohja = 0.0
		# Ilmeen oma avaus (nauru, hämmästys) pienenee puheen ajaksi ja tavut tulevat sen päälle: muuten suu jäisi
		# auki paikalleen, kun ilme avaa sitä enemmän kuin puhe.
		var ia := nimet.find("suu_auki")
		w[ia] = clampf(w[ia] * 0.6 + pohja + 0.3 * a, 0.0, 1.0)
		var il := nimet.find("suu_leve")
		w[il] = maxf(w[il], 0.35 * muoto * maxf(0.0, sin(_puhe_vaihe * 4.1)))
		var it := nimet.find("suu_torvi")
		w[it] = maxf(w[it], 0.4 * muoto * maxf(0.0, sin(_puhe_vaihe * 4.1 + PI)))
	_viety = w
	for e: Array in _mis:
		var mi: MeshInstance3D = e[0]
		if is_instance_valid(mi):
			var kartta: PackedInt32Array = e[1]
			for i in w.size():
				if kartta[i] >= 0:
					mi.set_blend_shape_value(kartta[i], w[i])
	# Hampaat ja kieli näkyviin vasta, kun suu liikkuu: levossa huulten raosta näkyisi vaalea viiva, ja suljetun suun
	# takana niitä ei tarvita.
	if _suu != null and is_instance_valid(_suu):
		var auki := false
		for nimi: String in SUUN_KANAVAT:
			if w[nimet.find(nimi)] > 0.03:
				auki = true
				break
		_suu.visible = auki
		if is_instance_valid(_runko) and _suu.layers != _runko.layers:
			_suu.layers = _runko.layers  # hahmo siirrettiin omalle näkyvyyskerrokselle luonnin jälkeen (ilta_room.gd set_layers)


static func _s16(x: int) -> int:
	return x - 65536 if x >= 32768 else x


## Ilmedata: pisteet (perusverkko, dm), UV-ruudukko ja kanavien siirrot tiheinä tauluina (dm) pisteittäin.
static func _lataa() -> Dictionary:
	var valmis: Variant = Lukko.hae(_data, "d")
	if valmis != null:
		return valmis
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "ILM3":
		push_error("Ilmeet: " + DATA + " puuttuu tai on väärää muotoa (tools/blender/ilmeet_data.py)")
		return {}
	var n := f.get_32()
	var nuv := f.get_32()
	var nu := f.get_32()
	var pos := PackedVector3Array()
	pos.resize(n)
	for i in n:
		f.get_32()
		var x := f.get_float()
		var y := f.get_float()
		var z := f.get_float()
		pos[i] = Vector3(x, y, z)
	var grid := {}
	var uvs := PackedVector2Array()
	var uvk := PackedInt32Array()
	uvs.resize(nuv)
	uvk.resize(nuv)
	for i in nuv:
		var u := f.get_float()
		var v := f.get_float()
		uvs[i] = Vector2(u, v)
		uvk[i] = f.get_32()
		var key := Vector2i(roundi(u * Q), roundi(v * Q))
		if grid.has(key):
			(grid[key] as Array).append(i)
		else:
			grid[key] = [i]
	var yks := {}
	for i in nu:
		var ln := f.get_8()
		var nimi := f.get_buffer(ln).get_string_from_utf8()
		var m := f.get_32()
		var d := PackedVector3Array()
		d.resize(n)
		for j in m:
			var k := f.get_16()
			var dx := _s16(f.get_16())
			var dy := _s16(f.get_16())
			var dz := _s16(f.get_16())
			d[k] = Vector3(dx, dy, dz) * 0.001
		yks[nimi] = d
	var kan := []
	for nimi: String in KANAVAT:
		var d := PackedVector3Array()
		d.resize(n)
		var osat: Dictionary = KANAVAT[nimi]
		for y: String in osat:
			if not yks.has(y):
				push_error("Ilmeet: yksikkö puuttuu datasta: " + y)
				continue
			var src: PackedVector3Array = yks[y]
			var wt := float(osat[y])
			for k in n:
				d[k] += src[k] * wt
		kan.append(d)
	var sisa := PackedByteArray()
	sisa.resize(n)
	for i in f.get_32():
		sisa[f.get_16()] = 1
	var osat := {}
	for i in f.get_32():
		var ln := f.get_8()
		var nimi := f.get_buffer(ln).get_string_from_utf8()
		var ks := PackedInt32Array()
		var uv := PackedVector2Array()
		ks.resize(f.get_32())
		uv.resize(ks.size())
		for j in ks.size():
			ks[j] = f.get_16()
			var u := f.get_float()
			var v := f.get_float()
			uv[j] = Vector2(u, v)
		var tri := PackedInt32Array()
		tri.resize(f.get_32() * 3)
		for j in tri.size():
			tri[j] = f.get_16()
		osat[nimi] = {"k": ks, "uv": uv, "tri": tri}
	var uusi := {"n": n, "pos": pos, "grid": grid, "uvs": uvs, "uvk": uvk, "kanavat": kan, "sisa": sisa, "osat": osat}
	Lukko.aseta(_data, "d", uusi)
	return uusi


## Rungon pisteet -> ilmedatan piste (tai -1) UV:n mukaan.
static func _kartta(uv: PackedVector2Array) -> PackedInt32Array:
	var d := _lataa()
	var grid: Dictionary = d.grid
	var uvs: PackedVector2Array = d.uvs
	var uvk: PackedInt32Array = d.uvk
	var out := PackedInt32Array()
	out.resize(uv.size())
	out.fill(-1)
	for v in uv.size():
		var kx := roundi(uv[v].x * Q)
		var ky := roundi(uv[v].y * Q)
		var bd := UV_TOL
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var cell: Variant = grid.get(Vector2i(kx + dx, ky + dy))
				if cell == null:
					continue
				for i: int in cell:
					var dd := uvs[i].distance_to(uv[v])
					if dd < bd:
						bd = dd
						out[v] = uvk[i]
	return out


static func _kopioi(src: ArrayMesh, out: ArrayMesh) -> void:
	for m in src.get_meta_list():
		out.set_meta(m, src.get_meta(m))


static func _lods(src: ArrayMesh, s: int, vcount: int) -> Dictionary:
	var out := {}
	var sd: Dictionary = RenderingServer.mesh_get_surface(src.get_rid(), s)
	for lod: Dictionary in sd.get("lods", []):
		var data: PackedByteArray = lod.index_data
		var idx := PackedInt32Array()
		if vcount <= 65535:
			idx.resize(data.size() / 2)
			for i in idx.size():
				idx[i] = data.decode_u16(i * 2)
		else:
			idx = data.to_int32_array()
		out[float(lod.edge_length)] = idx
	return out


const _SAILYTA := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE)


## Rungon verkko muotoavaimilla. Palauttaa {mesh, rep (pisteen k paikka rungon avaruudessa), on (onko k rungossa), skaala}.
## Rungossa on useita pintoja (iho ja erikseen huulet): jokainen yhdistetään UV:n mukaan, ja normaalit lasketaan pintojen yli.
static func _rungon_verkko(src: ArrayMesh) -> Dictionary:
	var avain := "r%d" % src.get_instance_id()
	var vanha: Variant = Lukko.hae(_valimuisti, avain)
	if vanha != null:
		return vanha
	var d := _lataa()
	if d.is_empty():
		return {}
	var t0 := Time.get_ticks_msec()
	var n: int = d.n
	var pos: PackedVector3Array = d.pos
	var kan: Array = d.kanavat
	var sisa: PackedByteArray = d.sisa
	var pinnat := []
	var rep := PackedVector3Array()
	rep.resize(n)
	var on := PackedByteArray()
	on.resize(n)
	var osumia := 0
	var kolmioita := 0
	for sf in src.get_surface_count():
		var arr := src.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var kartta := PackedInt32Array()
		if arr[Mesh.ARRAY_TEX_UV] != null:
			kartta = _kartta(arr[Mesh.ARRAY_TEX_UV])
		else:
			kartta.resize(vs.size())
			kartta.fill(-1)
		for v in vs.size():
			var k := kartta[v]
			if k >= 0 and on[k] == 0:
				on[k] = 1
				rep[k] = vs[v]
				osumia += 1
		# Kolmiot, joissa on yhdistetty piste: normaalit lasketaan näistä uudelleen jokaiselle kanavalle.
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var kolmiot := PackedInt32Array()
		var i := 0
		while i < idx.size():
			if kartta[idx[i]] >= 0 or kartta[idx[i + 1]] >= 0 or kartta[idx[i + 2]] >= 0:
				kolmiot.append(idx[i])
				kolmiot.append(idx[i + 1])
				kolmiot.append(idx[i + 2])
			i += 3
		kolmioita += kolmiot.size() / 3
		pinnat.append({"arr": arr, "vs": vs, "kartta": kartta, "kolmiot": kolmiot})
	if osumia < 1000:
		push_warning("Ilmeet: vain %d pistettä löytyi UV:n mukaan, ilmeitä ei lisätä" % osumia)
		return {}
	# Mittakaava: s = rungon ja perusverkon hajonnan suhde yhdistetyissä pisteissä.
	var cg := Vector3.ZERO
	var cb := Vector3.ZERO
	for k in n:
		if on[k] == 1:
			cg += rep[k]
			cb += pos[k]
	cg /= osumia
	cb /= osumia
	var sg := 0.0
	var sb := 0.0
	for k in n:
		if on[k] == 1:
			sg += (rep[k] - cg).length_squared()
			sb += (pos[k] - cb).length_squared()
	var s := sqrt(sg / sb)
	var jaannos := 0.0
	for k in n:
		if on[k] == 1:
			jaannos += ((rep[k] - cg) - (pos[k] - cb) * s).length_squared()
	jaannos = sqrt(jaannos / osumia)
	var n0 := _normaalit(pinnat, n, PackedVector3Array(), 0.0)
	# Kiertosuunnan merkki verkon omista normaaleista: laskettu normaali samaan suuntaan kuin tallennettu.
	var sama := 0.0
	for p: Dictionary in pinnat:
		var ns: PackedVector3Array = p.arr[Mesh.ARRAY_NORMAL]
		var kartta: PackedInt32Array = p.kartta
		for v in kartta.size():
			if kartta[v] >= 0:
				sama += n0[kartta[v]].dot(ns[v])
	var merkki := 1.0 if sama >= 0.0 else -1.0
	var muodot := []  # pinta -> kanava -> taulut
	for p in pinnat:
		muodot.append([])
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var n1 := _normaalit(pinnat, n, dk, s)
		for pi in pinnat.size():
			var p: Dictionary = pinnat[pi]
			var vs: PackedVector3Array = p.vs
			var ns: PackedVector3Array = p.arr[Mesh.ARRAY_NORMAL]
			var kartta: PackedInt32Array = p.kartta
			var dv := vs.duplicate()
			var dn := ns.duplicate()
			for v in vs.size():
				var k := kartta[v]
				if k >= 0:
					dv[v] = vs[v] + dk[k] * s
					if n1[k].distance_squared_to(n0[k]) > 1e-8:
						dn[v] = (ns[v] + (n1[k] - n0[k]) * merkki).normalized()
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = dv
			a[Mesh.ARRAY_NORMAL] = dn
			if p.arr[Mesh.ARRAY_TANGENT] != null:
				a[Mesh.ARRAY_TANGENT] = p.arr[Mesh.ARRAY_TANGENT]
			(muodot[pi] as Array).append(a)
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for nimi: String in KANAVAT:
		out.add_blend_shape(nimi)
	var c3_bitit := Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
	var c3_maski := ~(Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	for pi in pinnat.size():
		var p: Dictionary = pinnat[pi]
		var arr: Array = p.arr
		var vs: PackedVector3Array = p.vs
		var kartta: PackedInt32Array = p.kartta
		# Suun sisäpinta varjostimelle: CUSTOM3.r. Ei alfaa: OpenGL-piirto antaa puuttuvalle alfalle arvon 1 (V-601).
		var c3 := PackedFloat32Array()
		c3.resize(vs.size())
		for v in vs.size():
			if kartta[v] >= 0 and sisa[kartta[v]] == 1:
				c3[v] = 1.0
		arr[Mesh.ARRAY_CUSTOM3] = c3
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot[pi], _lods(src, pi, vs.size()),
			(src.surface_get_format(pi) & _SAILYTA & c3_maski) | c3_bitit)
		out.surface_set_material(pi, src.surface_get_material(pi))
	_kopioi(src, out)
	Lukko.aseta(_lahteet, out.get_instance_id(), src)
	print("ILMEET runko: %d pintaa, %d / %d pistettä, mittakaava %.4f, sovituksen jäännös %.1f mm, %d kolmiota, %d ms" % [pinnat.size(),
		osumia, n, s, jaannos * 1000.0, kolmioita, Time.get_ticks_msec() - t0])
	var r := {"mesh": out, "src": src, "rep": rep, "on": on, "skaala": s}
	r["suu"] = _suun_verkko(r)
	Lukko.aseta(_valimuisti, avain, r)
	return r


## Pehmeät normaalit yhdistetyille pisteille (taulu n) kaikkien pintojen kolmioista: pinta-alalla painotettu summa,
## siirto dk * s lisättynä. Sauman ja pintojen rajan kaksoispisteet saavat saman normaalin (sama k).
static func _normaalit(pinnat: Array, n: int, dk: PackedVector3Array, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(n)
	var siirto := not dk.is_empty()
	for p: Dictionary in pinnat:
		var vs: PackedVector3Array = p.vs
		var kartta: PackedInt32Array = p.kartta
		var kolmiot: PackedInt32Array = p.kolmiot
		var i := 0
		while i < kolmiot.size():
			var a := kolmiot[i]
			var b := kolmiot[i + 1]
			var c := kolmiot[i + 2]
			var ka := kartta[a]
			var kb := kartta[b]
			var kc := kartta[c]
			var pa := vs[a]
			var pb := vs[b]
			var pc := vs[c]
			if siirto:
				if ka >= 0:
					pa += dk[ka] * s
				if kb >= 0:
					pb += dk[kb] * s
				if kc >= 0:
					pc += dk[kc] * s
			var fn := (pc - pa).cross(pb - pa)
			if ka >= 0:
				out[ka] += fn
			if kb >= 0:
				out[kb] += fn
			if kc >= 0:
				out[kc] += fn
			i += 3
	for k in n:
		out[k] = out[k].normalized()
	return out


## Hampaat (ikenineen) ja kieli: MakeHumanin assetit teeth_base ja tongue01 (CC0), joiden pisteet ja yksikkösiirrot
## ilmeet_data.py on laskenut perusverkon avaruuteen (pelin rungossa niitä ei ole). Paikka: perusverkon pisteet sovitetaan
## hahmon suun seutuun (mittakaava ja siirto suun ympäristön pisteistä, ei kiertoa), joten hampaat osuvat huulten taakse
## myös eri kokoisilla päillä. Kaksi pintaa: hampaat ja kieli. Rungon verkon avaruudessa. Muotoavaimia vain kanaville,
## jotka liikuttavat osia (suu_auki: alahampaat ja kieli seuraavat leukaa).
const SUUN_TEKSTUURIT := {
	"hampaat": ["res://assets/characters/mpfb/tex/teeth.png", Vector3(1.32, 1.22, 0.98), 0.35],
	"kieli": ["res://assets/characters/mpfb/tex/tongue01_diffuse.png", Vector3(1.0, 0.62, 0.62), 0.55],
}
const SUU_SHADER := "res://shaders/mpfb_suu.gdshader"


static func _suun_verkko(r: Dictionary) -> ArrayMesh:
	var d := _lataa()
	var n: int = d.n
	var pos: PackedVector3Array = d.pos
	var kan: Array = d.kanavat
	var osat: Dictionary = d.osat
	var rep: PackedVector3Array = r.rep
	var on: PackedByteArray = r.on
	var keski := Vector3(0.0, 6.65, 1.2)  # suun keskikohta perusverkossa (dm)
	var cg := Vector3.ZERO
	var cb := Vector3.ZERO
	var m := 0
	for k in n:
		if on[k] == 1 and pos[k].distance_to(keski) < 0.9:
			cg += rep[k]
			cb += pos[k]
			m += 1
	if m < 20:
		return null
	cg /= m
	cb /= m
	var yla := 0.0
	var ala := 0.0
	for k in n:
		if on[k] == 1 and pos[k].distance_to(keski) < 0.9:
			yla += (rep[k] - cg).dot(pos[k] - cb)
			ala += (pos[k] - cb).length_squared()
	var s := yla / ala
	var t := cg - cb * s
	# Kanavat, jotka liikuttavat suun osia
	var liikkuvat := PackedInt32Array()
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var liikkuu := false
		for nimi: String in osat:
			for k: int in osat[nimi].k:
				if dk[k] != Vector3.ZERO:
					liikkuu = true
					break
			if liikkuu:
				break
		if liikkuu:
			liikkuvat.append(c)
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var nimet := KANAVAT.keys()
	for c in liikkuvat:
		out.add_blend_shape(nimet[c])
	# Vanhoilla vartaloilla huulet ovat ohuemmat ja taaempana kuin sovitus olettaa: ylä- ja alahampaat siirtyvät erikseen taaksepäin
	# sen verran, kuin huulten taaimmainen kymmenes jää nuorten vartaloiden tasosta (ylähuuli 2, alahuuli 3 mm).
	var taakse := {}
	for h: Array in [["yla", 0.02, 0.22, 0.002], ["ala", -0.22, -0.02, 0.003]]:
		var erot := PackedFloat32Array()
		for k in n:
			var q := pos[k] - keski
			if on[k] == 1 and absf(q.x) < 0.2 and q.y > h[1] and q.y < h[2] and q.z > 0.0:
				erot.append(rep[k].z - pos[k].z * s - t.z)
		erot.sort()
		taakse[h[0]] = 0.0 if erot.size() < 20 else minf(0.0, erot[erot.size() / 10] + float(h[3]))
	var leuka: PackedVector3Array = kan[nimet.find("suu_auki")]  # liikkuu leuan mukana = alahampaat ja kieli
	# Suussa ei ole varjoa: valo himmenee etuhampaista taaksepäin (mpfb_suu.gdshader: etu_z ja syvyysrajat), muuten
	# takahampaat, ikenet ja kielen tyvi loistavat suusta. Syvyys mitataan etuhampaiden etupinnasta.
	var zmax := -INF
	for nimi: String in osat:
		for k: int in osat[nimi].k:
			zmax = maxf(zmax, pos[k].z * s + t.z + float(taakse.yla))
	var mk := s / 0.1  # pään mittakaava perusverkkoon nähden
	for nimi: String in osat:
		var ks: PackedInt32Array = osat[nimi].k
		var tri: PackedInt32Array = osat[nimi].tri
		var idx := PackedInt32Array()
		idx.resize(tri.size())
		var i := 0
		while i < tri.size():
			# obj: vastapäivään kierretty on etupuoli, Godot: myötäpäivään
			idx[i] = tri[i]
			idx[i + 1] = tri[i + 2]
			idx[i + 2] = tri[i + 1]
			i += 3
		var vs := PackedVector3Array()
		vs.resize(ks.size())
		for v in ks.size():
			var q := pos[ks[v]]
			vs[v] = q * s + t + Vector3(0, 0, taakse.yla if leuka[ks[v]] == Vector3.ZERO else taakse.ala)
			# Alaikenen alareuna (aina piilossa huulen takana) taaemmas: muuten se työntyy leuasta läpi, kun suu on täysin auki.
			if nimi == "hampaat" and leuka[ks[v]] != Vector3.ZERO:
				vs[v].z -= 0.06 * s * smoothstep(-0.1, -0.18, q.y - keski.y)
		# Normaalit datan pisteittäin (k), jotta UV-sauman kaksoispisteet saavat saman normaalin
		var nk := {}
		i = 0
		while i < idx.size():
			var fn := (vs[idx[i + 2]] - vs[idx[i]]).cross(vs[idx[i + 1]] - vs[idx[i]])
			for j in 3:
				var k := ks[idx[i + j]]
				nk[k] = (nk.get(k, Vector3.ZERO) as Vector3) + fn
			i += 3
		var ns := PackedVector3Array()
		ns.resize(ks.size())
		for v in ks.size():
			ns[v] = (nk.get(ks[v], Vector3.UP) as Vector3).normalized()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = osat[nimi].uv
		arr[Mesh.ARRAY_INDEX] = idx
		var muodot := []
		for c in liikkuvat:
			var dk: PackedVector3Array = kan[c]
			var dv := vs.duplicate()
			for v in ks.size():
				dv[v] = vs[v] + dk[ks[v]] * s
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = dv
			a[Mesh.ARRAY_NORMAL] = ns
			muodot.append(a)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot)
		var tx: Array = SUUN_TEKSTUURIT.get(nimi, SUUN_TEKSTUURIT.hampaat)
		var mat := ShaderMaterial.new()
		mat.shader = load(SUU_SHADER)
		mat.set_shader_parameter("albedo_tex", load(tx[0]))
		mat.set_shader_parameter("tint", tx[1])
		mat.set_shader_parameter("rough", tx[2])
		mat.set_shader_parameter("etu_z", zmax)
		mat.set_shader_parameter("syvyys_alku", 0.003 * mk)
		mat.set_shader_parameter("syvyys_loppu", 0.024 * mk)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## Kulmakarvat ja ripset: piste seuraa rungon kolmea lähintä yhdistettyä pistettä (paino 1 / d²).
## xf = lisäverkon avaruus -> rungon verkon avaruus.
## Parran (mpfb_parta.gd) jokaisella pisteellä on juuri ihossa (metatiedot "juuri" = juuren numero, "iho" = juuren kolmion
## kärjet ja "iho_w" = painot): muotoavaimet saadaan samoista ihon pisteistä. Mukaan vain kanavat, jotka liikuttavat partaa.
static func _parran_verkko(src: ArrayMesh, r: Dictionary) -> ArrayMesh:
	if src == null or not src.has_meta("iho"):
		return null
	var avain := "p%d_%d" % [src.get_instance_id(), (r.mesh as ArrayMesh).get_instance_id()]
	var vanha: Variant = Lukko.hae(_valimuisti, avain)
	if vanha != null:
		return vanha.mesh
	var d := _lataa()
	var rep: PackedVector3Array = r.rep
	var on: PackedByteArray = r.on
	var paikat := {}
	for k in rep.size():
		if on[k] == 1:
			paikat[rep[k]] = k
	var iho: PackedVector3Array = src.get_meta("iho")
	var iho_w: PackedVector3Array = src.get_meta("iho_w")
	var juuri: PackedInt32Array = src.get_meta("juuri")
	var kk := PackedInt32Array()
	kk.resize(iho.size())
	for i in iho.size():
		kk[i] = paikat.get(iho[i], -1)
	var siirto := PackedVector3Array()  # juurten siirto yhdessä kanavassa
	siirto.resize(iho_w.size())
	var arr := src.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var nimet := KANAVAT.keys()
	var kan: Array = d.kanavat
	var s: float = r.skaala
	var muodot := []
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var suurin := 0.0
		for k in kk:
			if k >= 0:
				suurin = maxf(suurin, dk[k].length_squared())
		if sqrt(suurin) * s < 0.0003:
			continue
		for i in iho_w.size():
			var q := Vector3.ZERO
			for j in 3:
				if kk[i * 3 + j] >= 0:
					q += dk[kk[i * 3 + j]] * iho_w[i][j]
			siirto[i] = q * s
		var dv := vs.duplicate()
		for i in vs.size():
			dv[i] = vs[i] + siirto[juuri[i]]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = dv
		a[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		muodot.append(a)
		out.add_blend_shape(nimet[c])
	if muodot.is_empty():
		return null
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot, src.get_meta("lods", {}), src.surface_get_format(0) & _SAILYTA)
	_kopioi(src, out)
	Lukko.aseta(_lahteet, out.get_instance_id(), src)
	Lukko.aseta(_valimuisti, avain, {"mesh": out, "src": src})
	return out


static func _lisan_verkko(src: ArrayMesh, xf: Transform3D, r: Dictionary) -> ArrayMesh:
	if src == null:
		return null
	var avain := "l%d_%d" % [src.get_instance_id(), (r.mesh as ArrayMesh).get_instance_id()]
	var vanha: Variant = Lukko.hae(_valimuisti, avain)
	if vanha != null:
		return vanha.mesh
	var d := _lataa()
	var n: int = d.n
	var kan: Array = d.kanavat
	var rep: PackedVector3Array = r.rep
	var on: PackedByteArray = r.on
	var s: float = r.skaala
	var arr := src.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	# Ehdokkaat: rungon pisteet lisäverkon laatikossa (+4 cm)
	var box := AABB(xf * vs[0], Vector3.ZERO)
	for v in vs.size():
		box = box.expand(xf * vs[v])
	box = box.grow(0.04)
	var ehd := PackedInt32Array()
	for k in n:
		if on[k] == 1 and box.has_point(rep[k]):
			ehd.append(k)
	if ehd.size() < 3:
		return null
	var lahi := PackedInt32Array()
	lahi.resize(vs.size() * 3)
	var paino := PackedFloat32Array()
	paino.resize(vs.size() * 3)
	for v in vs.size():
		var p := xf * vs[v]
		var k0 := -1
		var k1 := -1
		var k2 := -1
		var d0 := INF
		var d1 := INF
		var d2 := INF
		for k in ehd:
			var dd := rep[k].distance_squared_to(p)
			if dd < d0:
				d2 = d1
				k2 = k1
				d1 = d0
				k1 = k0
				d0 = dd
				k0 = k
			elif dd < d1:
				d2 = d1
				k2 = k1
				d1 = dd
				k1 = k
			elif dd < d2:
				d2 = dd
				k2 = k
		var w0 := 1.0 / (d0 + 1e-8)
		var w1 := 1.0 / (d1 + 1e-8)
		var w2 := 1.0 / (d2 + 1e-8)
		var ws := w0 + w1 + w2
		lahi[v * 3] = k0
		lahi[v * 3 + 1] = k1
		lahi[v * 3 + 2] = k2
		paino[v * 3] = w0 / ws
		paino[v * 3 + 1] = w1 / ws
		paino[v * 3 + 2] = w2 / ws
	var inv := xf.basis.inverse()
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for nimi: String in KANAVAT:
		out.add_blend_shape(nimi)
	var muodot := []
	for c in kan.size():
		var dk: PackedVector3Array = kan[c]
		var dv := vs.duplicate()
		for v in vs.size():
			dv[v] = vs[v] + inv * ((dk[lahi[v * 3]] * paino[v * 3] + dk[lahi[v * 3 + 1]] * paino[v * 3 + 1] + dk[lahi[v * 3 + 2]] * paino[v * 3 + 2]) * s)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = dv
		if arr[Mesh.ARRAY_NORMAL] != null:
			a[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_TANGENT] != null:
			a[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		muodot.append(a)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, muodot, _lods(src, 0, vs.size()), src.surface_get_format(0) & _SAILYTA)
	out.surface_set_material(0, src.surface_get_material(0))
	_kopioi(src, out)
	Lukko.aseta(_lahteet, out.get_instance_id(), src)
	Lukko.aseta(_valimuisti, avain, {"mesh": out, "src": src})
	return out
