extends Node3D
## Kainuun rönttösten leivonta mökin keittiössä pelimaailmassa: leivinlauta työtasolla ikkunan alla, pelaajan oma
## 3D-hahmo minäkuvana (kädet näkyvät, pää piilossa kuten laituri_game.gd) ja kolme rönttöstä alusta loppuun.
## Vaiheet yhtä rönttöstä kohti:
##   "kaulinta": ruistaikinapallo ohueksi kuoreksi pulikalla. Hiiren nappi pohjassa painetaan, veto edestakaisin kaulii,
##               ja kuori pyörähtää joka vedolla. Paksuusmittari: päästä irti vihreällä; liian ohut repeää (uusi pallo).
##   "tayte":    lusikalla kolme nokaretta peruna-puolukkatäytettä kulhosta kuoren keskelle (klikkaa kulhoa, sitten
##               kuorta) ja levitys tasaiseksi lusikan selällä (nappi pohjassa).
##   "nypyt":    reuna rypytetään: nipistä jokaista reunan kohtaa (renkaat), reuna nousee täytteen ympärille.
##   "siirto":   valmis rönttönen nostetaan pellille (itsestään).
## Kolmen jälkeen pelti uuniin (lieden uuni, mokki_interior.gd uuni), vartti aikaa, ja lopuksi voisulan sively sudilla.
## Esikuva (docs/minipelien-grafiikka.md): pyöreä avoin piirakka, kuori ruista, täyte punaruskea (peruna, ruisjauho ja
## survottu puolukka sekaisin), reuna rypytetty käsin, paiston jälkeen voisula.
## Sijoitus: mokki_interior.gd:n lapsi kohdassa LEIVONTA. Pelin avaruus: origo työtason pinnalla leivinlaudan keskellä,
## +X oikealle, -Z seinään (pelaajasta poispäin), +Z pelaajaan. F pohjassa keskeyttää. Humalassa käsi huojuu.
## finished(ok) kertoo, valmistuiko erä; laatu (0..1) on luettavissa sen jälkeen.

const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const Huutelu := preload("res://scripts/huutelu.gd")

signal finished(ok: bool)
signal comment(text: String)
signal huuto(nimi: String, teksti: String)

const FOV := 42.0
const MAARA := 3  # rönttösiä erässä
const YL := 0.018  # leivinlaudan paksuus = pinnan korkeus työtasosta
const LAUTA := Vector2(0.62, 0.40)
const TYO := Vector3(-0.02, YL, -0.04)  # työkohta laudalla: kuoren keskikohta
const KULHO := Vector3(0.44, 0.0, 0.03)
const KULHO_R := 0.105
const KULHO_H := 0.078
const PELTI := Vector3(-0.56, 0.0, -0.005)
const KASARI := Vector3(-0.235, YL, 0.03)  # voisulakasari laudan vasemmassa reunassa (voiteluvaiheessa)
const PELTI_KOKO := Vector2(0.40, 0.33)
const PELTI_Y := 0.012  # leivinpaperin pinta pellin alapinnasta
const PAIKAT := [Vector3(0.095, 0, 0.075), Vector3(-0.095, 0, 0.075), Vector3(0.0, 0, -0.075)]  # rönttösten paikat pellillä
const PALLOT := [Vector3(0.268, YL, -0.15), Vector3(0.272, YL, -0.078)]  # odottavat taikinapallot laudan oikeassa reunassa
const JAUHOKASA := Vector3(0.268, YL, -0.005)
# Kuori: pallo litistettynä, kaulittuna ohut kiekko. Mitat hieman oikeaa isommat (oikea kuori 12..14 cm), jotta rypyt erottuvat.
const R0 := 0.036
const T0 := 0.019
const R_OK := Vector2(0.079, 0.091)  # sopivan ohut: keskisäde tällä välillä (n. 3,0..3,9 mm)
const R_REPEAA := 0.1  # tätä isompana kuori repeää
const REUNA := 0.024  # rypytettävän reunan leveys
const NYPYT := 14
const SPR := 6  # kehän näytteitä ryppyä kohti
const NA := NYPYT * SPR  # kuoren kehän näytteet
const KAULINTA_K := 0.052  # säteen kasvu kaulintametriä kohti (vedon suuntaan)
const PUL_R := 0.016  # pulikan säde keskeltä
const PUL_L := 0.42
const PUL_OTE := 0.15  # kämmenten etäisyys pulikan keskeltä
const PUL_LEPO := Vector3(-0.06, YL + PUL_R, -0.182)  # pulikka laudan takareunassa, kun sillä ei kaulita
const KAULINTA_Z := 0.125  # kaulinnan liikerata työkohdasta eteen ja taakse
# Täyte: napakoordinaatisto (keskipiste + NR rengasta x NS lohkoa), korkeus metreinä.
const NR := 7
const NS := 28
const NOKAREITA := 3
const NOKARE_H := 0.019
const NOKARE_S := 0.017
const SIVELLIN := 0.026  # lusikan levityssäde
const TASAINEN := 0.9  # näin suuri osa täytealasta peitossa: valmis
const NYPPY_OSUMA := 0.024  # nipistys osuu, kun kursori on näin lähellä reunan kohtaa (m)
const VOI_AIKA := 1.1  # sivelyä rönttöstä kohti (s)
const TAIKINA := Color(0.56, 0.43, 0.29)  # ruistaikina
const JAUHOINEN := Color(0.78, 0.7, 0.58)
const PAISTETTU := Color(0.5, 0.31, 0.15)
const RUSKEA := Color(0.3, 0.17, 0.08)  # paistuneet rypyn harjat
const TAYTE := Color(0.64, 0.4, 0.37)  # peruna, ruisjauho ja survottu puolukka: punaruskea sose (pintakuvio tummentaa)
const TAYTE_P := Color(0.5, 0.22, 0.15)  # paistettuna tummempi
## Pinsettiote (Ote.pinch): ohut varsi peukalon ja etusormen päiden välissä, kämmen alaspäin (laituri_game.gd NAULA_PINCH).
const PINCH := {"etu": [0.4, 0.4, 0.2], "sivu": -0.4, "kallistus": PI / 4.0}
const SILMA := Vector3(0.02, 0.56, 0.22)  # silmä työvaiheissa (pelin avaruus) ja katseen kohde
const KATSE := Vector3(0.0, 0.0, -0.06)
const SILMA_TAYTE := SILMA + Vector3(0.17, 0.0, 0.0)  # silmä täytettä lusikoidessa (kulho näkyviin)
const SILMA_VOITELU := PELTI + Vector3(0.05, 0.5, 0.3)  # silmä pellin yllä
const NOJA := 0.5  # vartalon etunoja minäkuvassa (rad)
const HARTIAT := Vector3(0.0, -0.21, 0.13)  # hartioiden keskikohta silmästä (pää kumarassa: silmät hartioiden edellä)
## Työkalun (lusikka, suti) ote: pinsettiotteen kohta varressa (työkalun origosta ylös) ja kärjen paikka (alas).
const LUSIKKA_OTE := 0.035
const LUSIKKA_KARKI := -0.078
const SUTI_OTE := 0.055  # otekohta varressa: käsi pysyy rönttösten reunojen yläpuolella
const SUTI_KARKI := -0.105
const SORMET_R := Vector3(-0.5, 0, -0.87)  # oikean käden rystysten suunta työkalua pidellessä (eteen vasemmalle)
## Pinsettiote (_ratkaise_ote): käsi jatkaa kyynärvartta; työkalun varsi kääntyy sormenpäiden välissä (kuin kynä), kun
## työpää kallistuu enemmän kuin käsi.
const RANNE_NOUSU := 0.0  # käden suunta kyynärvarren linjasta ylös (rad); otteessa peukalo on ylhäällä, joten tämä on ranteen sivutaivutus
const KAANTO_MAX := 1.15  # varren yläpää kääntyy otteessa enintään näin paljon ranteeseen päin (rad)
const KAANTO_MIN := -0.3
const KYYNAR := Vector3(0.4, -0.1, 0.15)  # kyynärpään vihje olkapää-ranne-janan keskeltä (oikea käsi; vasen peilataan)

const KERRONTA := {
	"alku": "Rönttösten leivonta: kolme kappaletta.",
	"kaulinta": "Kauli kuori ohueksi.",
	"sopiva": "Sopivan ohut. Päästä irti.",
	"repesi": "Liian ohut, kuori repesi! Uusi pallo.",
	"tayte": "Kolme lusikallista täytettä kuoren keskelle.",
	"levita": "Levitä täyte tasaiseksi lusikan selällä.",
	"nypyt": "Rypytä reuna: nipistä jokaisesta kohdasta.",
	"siirto": "Pellille.",
	"uuniin": "Pelti uuniin, 250 astetta.",
	"paisto": "Vartin päästä...",
	"uunista": "Kullanruskeita!",
	"voitelu": "Sivele voisulaa päälle.",
	"valmis": "Kolme rönttöstä valmiina!",
}
## Kuulolla olevan (Santtu tai kuka tahansa lähellä) huudot: laji -> [[kenelle, repliikki]].
const HUUDOT := {
	"alku": [["", "Ruisjauhoa lautaan, ettei tartu!"], ["santtu", "Mummon ohje: kuoren läpi pitää näkyä lauta."]],
	"kaulinta": [["", "Ohueksi, ohueksi!"], ["", "Kauli tasaisesti, ei yhestä kohtaa."]],
	"ohut": [["", "Nyt riittää! Kohta se repiää."]],
	"repesi": [["", "Repesi! Pallolle ja uusiksi."], ["santtu", "No niin. Ei se oo nuottapaperia."]],
	"tayte": [["", "Täytettä reilusti, ei siinä säästellä."], ["", "Keskelle, ja reuna jätetään vappaaksi."]],
	"ohi": [["", "Keskelle, ei laudalle!"], ["", "Kuoren päälle se täyte kuuluu."]],
	"levita": [["", "Levitä tasaseksi, reunaa myöten."]],
	"nypyt": [["", "Reuna ylös ja nyppy nyppyyn."], ["", "Peukalolla ja etusormella, vieri viereen."]],
	"vino": [["", "Tasaväliset rypyt, ei sinne päin!"]],
	"pellille": [["", "Komia! Pellille vaan."], ["", "Yks valmis. Seuraava."]],
	"pellille_vika": [["", "Komia! Pellille vaan."], ["", "Siinä viimenen. Pelti uuniin."]],
	"uuni": [["", "Uuni on kuuma. Vartti riittää."], ["santtu", "Älä polta. Mummo kääntys haudassaan."]],
	"voi": [["", "Voisulaa päälle heti, niin kuori pehmenee."], ["", "Sivele reilusti. Voi ei oo myrkkyä."]],
	"valmis": [["", "Tulipa komeita. Kahvit tulille!"], ["santtu", "Kainuulainen rönttönen, ei muuta."]],
}

var drunk := 0.0
var player_look: Dictionary = {}  # oletus: Looks.player()
## Lieden uuni (mokki_interior.gd uuni): {"luukku", "kahva", "sisus", "koko", "kannakkeet"}; tyhjä = ei uunikuvaa.
var uuni: Dictionary = {}
## Kuulolla olevat (main.gd _huutelijat): huutelevat ohjeita tuvasta tai pihalta (huutelu.gd).
var huutelijat: Array = []
var autopilot := false  # testit: peli pelaa itsensä
var autopilot_virhe := 0.0  # testit: botin huolimattomuus 0..1 (vinot rypyt, epätasainen täyte)
var laatu := 0.0  # valmiin erän laatu 0..1

var _cam: Camera3D
var _prev_cam: Camera3D
var _valo: OmniLight3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _fade: ColorRect
var _huutelu := Huutelu.new()
var _ch: Node3D
var _olka0 := Vector3.ZERO
var _olka_r := Vector3(0.19, 0, 0)  # oikea olkapää hartioiden keskeltä (hahmon avaruus)
var _l1 := 0.26  # olkavarsi ja kyynärvarsi (m)
var _l2 := 0.26
var _kasi_y := Vector3.UP  # käden suunta (ranne -> keskisormen tyvi) käden luun avaruudessa
var _kaanto := 0.0  # työkalun varren kääntö otteessa nyt (rad)
var _phase := ""
var _t := 0.0  # vaiheen aika
var _aika := 0.0
var _done := false
var _say := ""
var _say_t := 0.0
var _himmennys := 1.0  # ruudun musta 0..1
var _himm_kohde := 0.0
var _silma := SILMA
var _katse := KATSE
var _silma_k := SILMA
var _katse_k := KATSE
# Hiiri
var _raw := Vector2.ZERO
var _lmb := false
var _klikit: Array = []  # käsittelemättömät painallukset (ruudun paikka)
var _osoitin := Vector3.ZERO  # kursori laudan tasolla (pelin avaruus), humala mukana
# Lavasteet ja välineet
var _pulikka: Node3D
var _pulikka_m: MeshInstance3D
var _pul_p := Vector3.ZERO
var _pul_kierto := 0.0
var _kammen_z := 0.0
var _lusikka: Node3D
var _nokare: MeshInstance3D
var _suti: Node3D
var _kasari: Node3D
var _pallot: Array = []  # odottavat taikinapallot
var _polly: CPUParticles3D
var _hoyry: CPUParticles3D
var _pelti: Node3D
var _luukku_alku := 0.0
var _uunivalo: OmniLight3D
var _hehku: MeshInstance3D
var _kinnas: Node3D
# Rönttöset: {"n", "kuori", "tayte", "sade", "p", "p_k", "h", "rf", "kulma", "paisto", "voi", "mat", "tmat", "marjat"}
var _nyt: Dictionary = {}
var _valmiit: Array = []
var _nro := 0
var _irti_t := 0.0  # kaulinta: nappi ylhäällä vihreällä
var _sopiva_sanottu := false
var _ohut_sanottu := false
var _repeamat := 0
var _nokareita := 0
var _lusikassa := false
var _lus_tila := ""  # "", "kauha", "pudotus"
var _lus_t := 0.0
var _lus_kohde := Vector3.ZERO
var _lus_p := Vector3.ZERO
var _peitto := 0.0
var _tavoite_h := 0.008
var _nyppy_i := -1  # viimeksi nipistetty
var _nyppy_t := 9.0
var _kasi_r := Vector3.ZERO  # oikean käden kohde (pehmennetty)
var _siirto_a := Vector3.ZERO
var _siirto_b := Vector3.ZERO
var _luukku := 0.0  # uunin luukun kulma (rad)
var _voi_kohde := -1
var _laadut: Array = []
var _osat: Dictionary = {}  # nykyisen rönttösen laatuosat
var _pallo_lento := -1.0


func _ready() -> void:
	add_to_group("minipeli")
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.1  # oma kaulus aivan silmän alla jää pois
	add_child(_cam)
	_cam.current = true
	_valo = OmniLight3D.new()  # työvalo laudan yllä: ikkunan valo ei yksin riitä tason pintaan
	_valo.position = Vector3(0.12, 0.62, 0.12)
	_valo.omni_range = 2.4
	_valo.light_energy = 0.75
	_valo.light_color = Color(1.0, 0.93, 0.8)
	_valo.shadow_enabled = true
	_valo.shadow_bias = 0.02
	add_child(_valo)
	_rakenna_lavasteet()
	_rakenna_hahmo()
	_build_hud()
	_huutelu.rivit = HUUDOT
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: huuto.emit(nimi, rivi))
	CamCtl.free_mouse = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not uuni.is_empty():
		_luukku_alku = (uuni.luukku as Node3D).rotation.x
	_uusi_piiras()
	_vaihe("alku")


func _exit_tree() -> void:
	CamCtl.free_mouse = false
	if not uuni.is_empty() and is_instance_valid(uuni.luukku):
		(uuni.luukku as Node3D).rotation.x = _luukku_alku
	if is_instance_valid(_prev_cam) and is_instance_valid(_cam) and _cam.current:
		_prev_cam.current = true


# --- Verkot --------------------------------------------------------------------------------------------------------

static func _vmat(karheus := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = karheus
	return m


## Saumaton kohinatekstuuri: liuku [[kohta, väri], ...] (albedo, kerrotaan pistevärillä) tai normaalikartta (kohouma).
static func _kohinakuva(taajuus: float, liuku: Array, normaali := false, soluinen := false, kohouma := 6.0, oktaavit := 4) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR if soluinen else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = taajuus
	n.fractal_octaves = oktaavit
	n.seed = 11
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	if normaali:
		t.as_normal_map = true
		t.bump_strength = kohouma
	else:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(liuku.map(func(e: Array) -> float: return e[0]))
		g.colors = PackedColorArray(liuku.map(func(e: Array) -> Color: return e[1]))
		t.color_ramp = g
	return t


## Pisteväreillä sävytetty pinta, jossa kohinatekstuuri tuo pienen kuvion (jauhon laikut, täytteen marjat) ja kohouman.
## Kolmitasoprojektio kappaleen omassa avaruudessa: verkko rakennetaan joka ruutu uudelleen ilman UV-koordinaatteja.
static func _pintamat(karheus: float, kuva: Texture2D, kohouma: Texture2D, toisto: float, kohouman_voima := 0.6) -> StandardMaterial3D:
	var m := _vmat(karheus)
	m.albedo_texture = kuva
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * toisto
	m.normal_enabled = true
	m.normal_texture = kohouma
	m.normal_scale = kohouman_voima
	return m


## Pyörähdyskappale Y-akselin ympäri. Profiili [Vector2(säde, korkeus)] kulkee ulkopintaa ylös, reunan yli ja sisäpintaa
## alas (tässä järjestyksessä pinnat osoittavat ulospäin); varit profiilin pisteittäin tai tyhjä.
static func _sorvi(prof: PackedVector2Array, varit: PackedColorArray, n := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := prof.size()
	for j in n:
		var a := TAU * j / n
		for i in m:
			st.set_color(varit[i] if varit.size() == m else Color.WHITE)
			st.add_vertex(Vector3(prof[i].x * cos(a), prof[i].y, prof[i].x * sin(a)))
	for j in n:
		var j2 := (j + 1) % n
		for i in m - 1:
			var v := j * m + i
			var w := j2 * m + i
			st.add_index(v)
			st.add_index(w)
			st.add_index(v + 1)
			st.add_index(w)
			st.add_index(w + 1)
			st.add_index(v + 1)
	st.generate_normals()
	return st.commit()


static func _kohina(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)


func _keskisade(d: Dictionary) -> float:
	var s := 0.0
	for r: float in d.sade:
		s += r
	return s / NA


func _paksuus(d: Dictionary) -> float:
	var rm := _keskisade(d)
	return T0 * (R0 / rm) * (R0 / rm)


## Rypyn määrä kehän näytteessä j: rypyn k keskikohta on näytteessä k * SPR + (SPR - 1) / 2, naapurit sulautuvat.
func _ryppy(d: Dictionary, j: int) -> float:
	var u := (float(j) - (SPR - 1) / 2.0) / SPR
	var k0 := floori(u)
	var f := u - float(k0)
	f = f * f * (3.0 - 2.0 * f)
	var p: PackedFloat32Array = d.p
	return lerpf(p[posmod(k0, NYPYT)], p[posmod(k0 + 1, NYPYT)], f)


## Kuoren poikkileikkaus kehän näytteessä j: 9 pistettä (säde, korkeus) pohjan ulkoreunasta reunan yli keskelle ja värit.
## Rypyttämätön reuna makaa laudalla; rypytetty kääntyy saranakohdan (R - REUNA) ympäri pystyyn. Nipistyksen kohdalla
## (rypyn keskellä) reuna on korkeampi ja kallistuu täytteen päälle, rypyn väleissä se pullistuu ulos.
func _profiili(d: Dictionary, j: int, t: float) -> Array:
	var sade: PackedFloat32Array = d.sade
	var r: float = sade[j]
	var p := _ryppy(d, j)
	var paisto := float(d.paisto)
	var reuna := minf(REUNA, r * 0.45)
	var rh := r - reuna
	var w := cos(TAU * ((float(j) + 0.5) / SPR - 0.5))  # +1 rypyn keskellä (nipistys), -1 rypyn väleissä
	var kulma := p * (1.5 + 0.3 * w)
	var aalto := -0.0045 * p * w
	var dv := Vector2(cos(kulma), sin(kulma))  # reunakaistan suunta (säde, korkeus)
	var nv := Vector2(sin(kulma), -cos(kulma))  # kaistan ulko- eli alapinnan normaali
	var tr := lerpf(t, maxf(t, 0.0045), p)
	var hinge := Vector2(rh, t)
	var karki := hinge + dv * (reuna - 0.3 * t * (1.0 - p)) + Vector2(aalto, 0.005 * p * (0.5 + 0.5 * w))
	var pts: Array = [
		Vector2(rh + tr * sin(kulma) * 0.9, 0.0),
		hinge + nv * tr,
		hinge + dv * reuna * 0.5 + nv * tr + Vector2(aalto * 0.5, 0.0),
		karki + nv * tr * lerpf(0.5, 1.0, p),
		karki,
		hinge + dv * reuna * 0.5 + Vector2(aalto * 0.5, 0.0),
		Vector2(rh - 0.004, t),
		Vector2(rh * 0.55, t * 1.02),
		Vector2(0.0, t * 1.04),
	]
	var pohja := TAIKINA.lerp(PAISTETTU, paisto)
	var jauho := TAIKINA.lerp(JAUHOINEN, 0.5).lerp(PAISTETTU.lightened(0.12), paisto)
	var harja := pohja.lerp(RUSKEA, paisto * (0.3 + 0.25 * _kohina(floori(float(j) / SPR), 7) + 0.3 * (0.5 + 0.5 * w)) * p)
	var varit: Array = [pohja, pohja, pohja.lerp(harja, 0.5), harja, harja, jauho.lerp(harja, 0.4 * p), jauho, jauho, jauho]
	return [pts, varit]


func _kuoren_verkko(d: Dictionary) -> ArrayMesh:
	var t := _paksuus(d)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 9
	for j in NA:
		var a := TAU * j / NA
		var pr := _profiili(d, j, t)
		var pts: Array = pr[0]
		var varit: Array = pr[1]
		for i in m:
			var q: Vector2 = pts[i]
			st.set_color(varit[i])
			st.add_vertex(Vector3(q.x * cos(a), maxf(q.y, 0.0), q.x * sin(a)))
	for j in NA:
		var j2 := (j + 1) % NA
		for i in m - 1:
			var v := j * m + i
			var w := j2 * m + i
			st.add_index(v)
			st.add_index(w)
			st.add_index(v + 1)
			st.add_index(w)
			st.add_index(w + 1)
			st.add_index(v + 1)
	st.generate_normals()
	return st.commit()


func _tayte_i(k: int, s: int) -> int:
	return 0 if k == 0 else 1 + (k - 1) * NS + posmod(s, NS)


func _tayte_p(d: Dictionary, k: int, s: int) -> Vector2:
	if k == 0:
		return Vector2.ZERO
	var a := TAU * float(s) / NS
	return Vector2(cos(a), sin(a)) * (float(d.rf) * float(k) / NR)


## Täytteen pinta: korkeuskenttä kuoren päällä. Tyhjä kohta jää hiukan kuoren pinnan alle (ei välky), reuna sulkeutuu kuoreen.
func _tayte_verkko(d: Dictionary) -> ArrayMesh:
	var t := _paksuus(d)
	var h: PackedFloat32Array = d.h
	var paisto := float(d.paisto)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vari := func(i: int) -> Color:
		var c := TAYTE.lerp(TAYTE_P, paisto)
		c = c.lerp(Color(0.82, 0.6, 0.45), 0.3 * _kohina(i, 1) * (1.0 - 0.5 * paisto))  # perunan vaaleammat kohdat
		if paisto > 0.0 and _kohina(i, 9) > 0.7:
			c = c.lerp(Color(0.2, 0.09, 0.05), 0.45 * paisto)  # paistopinnan tummat laikut
		return c
	st.set_color(vari.call(0))
	st.add_vertex(Vector3(0, t + h[0] - 0.0006, 0))
	for k in range(1, NR + 1):
		for s in NS:
			var i := _tayte_i(k, s)
			var q := _tayte_p(d, k, s)
			st.set_color(vari.call(i))
			st.add_vertex(Vector3(q.x, t + h[i] * (0.55 if k == NR else 1.0) - 0.0006, q.y))
	for s in NS:  # helma kuoren pintaan
		var q := _tayte_p(d, NR, s) * 1.03
		st.set_color(vari.call(_tayte_i(NR, s)).darkened(0.2))
		st.add_vertex(Vector3(q.x, t - 0.001, q.y))
	for s in NS:  # säde kasvaa ulospäin: kierto (keskus, s, s + 1) osoittaa ylös
		st.add_index(0)
		st.add_index(_tayte_i(1, s))
		st.add_index(_tayte_i(1, s + 1))
	for k in range(1, NR + 1):
		for s in NS:
			var a := _tayte_i(k, s)
			var b := _tayte_i(k, s + 1)
			var c := (1 + NR * NS + posmod(s, NS)) if k == NR else _tayte_i(k + 1, s)
			var e := (1 + NR * NS + posmod(s + 1, NS)) if k == NR else _tayte_i(k + 1, s + 1)
			st.add_index(a)
			st.add_index(c)
			st.add_index(b)
			st.add_index(b)
			st.add_index(c)
			st.add_index(e)
	st.generate_normals()
	return st.commit()


func _paivita(d: Dictionary, kuori := true, tayte := true) -> void:
	if kuori:
		(d.kuori as MeshInstance3D).mesh = _kuoren_verkko(d)
	if tayte:
		var tm: MeshInstance3D = d.tayte
		tm.visible = _tilavuus(d) > 0.0
		if tm.visible:
			tm.mesh = _tayte_verkko(d)
	(d.mat as StandardMaterial3D).roughness = lerpf(0.92, 0.38, float(d.voi))
	(d.mat as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color(1.0, 0.95, 0.8), float(d.voi))
	(d.tmat as StandardMaterial3D).roughness = lerpf(0.7, 0.4, float(d.voi))
	(d.n as Node3D).rotation.y = -float(d.kulma)


func _tilavuus(d: Dictionary) -> float:
	var h: PackedFloat32Array = d.h
	var v := h[0] * 0.25
	for k in range(1, NR + 1):
		for s in NS:
			v += h[_tayte_i(k, s)] * float(k)
	return v


# --- Lavasteet -----------------------------------------------------------------------------------------------------

func _osa(p: Node3D, m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


func _rakenna_lavasteet() -> void:
	# Leivinlauta: mäntylauta, etureunassa lista työtason reunaa vasten (pitää laudan paikallaan kaulitessa).
	var lauta := Node3D.new()
	lauta.name = "Leivinlauta"
	add_child(lauta)
	var puu := K.puu(Color(0.8, 0.62, 0.38), 0, 0.5)
	_osa(lauta, B.boxm(Vector3(LAUTA.x, YL, LAUTA.y)), Vector3(0, YL / 2.0, 0), puu)
	_osa(lauta, B.boxm(Vector3(LAUTA.x, 0.03, 0.02)), Vector3(0, YL - 0.015 - 0.012, LAUTA.y / 2.0 + 0.011), K.puu(Color(0.74, 0.56, 0.34), 0, 0.5))
	for k in 3:  # liimasaumat
		_osa(lauta, B.boxm(Vector3(LAUTA.x, 0.0006, 0.0015)), Vector3(0, YL + 0.0002, -0.1 + k * 0.1), B.mat(Color(0.6, 0.44, 0.26)))
	# Jauhotus työkohdan ympärillä ja jauhokasa laudan takanurkassa.
	_osa(lauta, _jauhotus(0.17, 11), TYO + Vector3(0, 0.0006, 0), _lapi_mat())
	_osa(lauta, _jauhotus(0.075, 5), JAUHOKASA + Vector3(0, 0.0007, 0), _lapi_mat())
	var kasa := _osa(lauta, _sorvi(PackedVector2Array([Vector2(0.042, 0.0), Vector2(0.03, 0.007), Vector2(0.014, 0.014), Vector2(0.0, 0.016)]),
		PackedColorArray(), 14), JAUHOKASA, _pintamat(1.0, _kohinakuva(0.03, [[0.0, Color(0.8, 0.76, 0.68)], [1.0, Color(1, 1, 1)]]),
		_kohinakuva(0.05, [], true), 14.0, 0.5))
	kasa.scale = Vector3(1.0, 1.0, 0.82)
	(kasa.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.85, 0.75)
	_rakenna_jauhopussi()
	_rakenna_kulho()
	_rakenna_pelti()
	# Pulikka: molemmista päistä kapeneva kaulin (pituus 34 cm), mesh Y-akselin ympäri ja käännetty X:n suuntaiseksi.
	_pulikka = Node3D.new()
	_pulikka.name = "Pulikka"
	add_child(_pulikka)
	var pp := PackedVector2Array()
	for i in 13:
		var u := float(i) / 12.0
		pp.append(Vector2(0.0 if i == 0 or i == 12 else lerpf(0.0095, PUL_R, sin(u * PI)), (u - 0.5) * PUL_L))
	_pulikka_m = _osa(_pulikka, _sorvi(pp, PackedColorArray(), 16), Vector3.ZERO, K.puu(Color(0.86, 0.72, 0.5), 1, 0.4))
	_pul_p = PUL_LEPO
	_pulikka.position = _pul_p
	_pulikka_m.basis = Basis(Vector3(0, 0, 1), PI / 2.0)
	# Lusikka: varsi +Y, pesä alhaalla; nokare täytettä pesässä.
	_lusikka = Node3D.new()
	_lusikka.name = "Lusikka"
	add_child(_lusikka)
	var ter := K.rosteri(Color(0.8, 0.81, 0.83))
	_osa(_lusikka, B.boxm(Vector3(0.011, 0.115, 0.0022)), Vector3(0, 0.0, 0), ter)
	_osa(_lusikka, B.boxm(Vector3(0.016, 0.03, 0.0026)), Vector3(0, 0.068, 0), ter)
	var pesa := _osa(_lusikka, B.sphere(0.5, 14), Vector3(0, -0.078, 0.004), ter)
	pesa.scale = Vector3(0.038, 0.056, 0.012)
	var nm := _taytemat()
	nm.vertex_color_use_as_albedo = false
	nm.albedo_color = TAYTE
	_nokare = _osa(_lusikka, B.sphere(0.5, 12), Vector3(0, -0.08, 0.013), nm)
	_nokare.scale = Vector3(0.034, 0.048, 0.024)
	_nokare.visible = false
	# Voisula ja suti (näkyviin voiteluvaiheessa).
	_rakenna_voi()
	# Taikinapallot odottamassa.
	for k in MAARA - 1:
		var pm := _taikinamat()
		pm.vertex_color_use_as_albedo = false
		pm.albedo_color = TAIKINA.lerp(JAUHOINEN, 0.3)
		var pl := _osa(self, B.sphere(R0 * 0.88, 18), PALLOT[k] + Vector3(0, R0 * 0.62, 0), pm)
		pl.scale = Vector3(1.0, 0.72, 1.0)
		_pallot.append(pl)
	# Jauhopöly kaulitessa ja höyry valmiista rönttösistä.
	_polly = _hiukkaset(Color(0.97, 0.94, 0.88, 0.3), 0.012, 0.5, Vector3(0, 0.14, 0), 0.2)
	_polly.amount = 14
	_polly.one_shot = true
	_polly.explosiveness = 0.8
	_hoyry = _hiukkaset(Color(1, 1, 1, 0.09), 0.045, 2.0, Vector3(0, 0.1, 0), 0.4)
	_hoyry.gravity = Vector3(0, 0.03, 0)
	_hoyry.amount = 9


## Täytteen pinta: perunasose, jossa survotun puolukan kuoria (tummanpunaiset pilkut) ja möykkyinen kohouma.
func _taytemat() -> StandardMaterial3D:
	# Sileä sose: väri pisteväreistä ja pehmeä kohouma; kuviona vain harvat pyöreät puolukan kuoren palat (solukohinan
	# solujen keskipisteet). Juovainen tai tiheä pilkutus näytti jauhelihalta.
	return _pintamat(0.72, _kohinakuva(0.03, [[0.0, Color(0.5, 0.17, 0.22)], [0.045, Color(0.56, 0.24, 0.28)], [0.085, Color(0.96, 0.94, 0.93)],
		[1.0, Color(1, 1, 1)]], false, true, 6.0, 1), _kohinakuva(0.02, [], true, false, 6.0, 2), 9.0, 0.5)


## Ruistaikinan pinta: jauhon vaaleat laikut ja leseen tummat pilkut, hienoinen kohouma.
func _taikinamat() -> StandardMaterial3D:
	return _pintamat(0.92, _kohinakuva(0.045, [[0.0, Color(0.74, 0.7, 0.66)], [0.35, Color(0.9, 0.88, 0.85)], [0.7, Color(1, 1, 1)],
		[1.0, Color(1.0, 1.0, 1.0)]]), _kohinakuva(0.06, [], true, false, 4.0), 11.0, 0.45)


func _vari_mat(c: Color, karheus := 0.85) -> StandardMaterial3D:
	var m := B.mat(c)
	m.roughness = karheus
	return m


func _lapi_mat() -> StandardMaterial3D:
	var m := _vmat(1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Jauho laikkuina: kohina ohentaa peittoa paikoin (ei tasaista sumua).
	m.albedo_texture = _kohinakuva(0.02, [[0.0, Color(1, 1, 1, 0.3)], [0.4, Color(1, 1, 1, 0.65)], [0.65, Color(1, 1, 1, 0.95)], [1.0, Color(1, 1, 1, 1)]])
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 5.0
	return m


## Jauhoinen läiskä laudalla: epätasainen kiekko, reunalta läpinäkyvä.
func _jauhotus(r: float, siemen: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 30
	st.set_normal(Vector3.UP)
	st.set_color(Color(0.95, 0.92, 0.85, 0.5))
	st.add_vertex(Vector3.ZERO)
	for ring in 2:
		for j in n:
			var a := TAU * j / n
			var rr := r * (0.55 if ring == 0 else 1.0) * (0.82 + 0.3 * _kohina(j, siemen + ring))
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.95, 0.92, 0.85, 0.42 if ring == 0 else 0.0))
			st.add_vertex(Vector3(cos(a) * rr, 0, sin(a) * rr))
	for j in n:
		var j2 := (j + 1) % n
		st.add_index(0)
		st.add_index(1 + j)
		st.add_index(1 + j2)
		st.add_index(1 + j)
		st.add_index(1 + n + j)
		st.add_index(1 + j2)
		st.add_index(1 + j2)
		st.add_index(1 + n + j)
		st.add_index(1 + n + j2)
	return st.commit()


func _hiukkaset(c: Color, koko: float, elinaika: float, nopeus: Vector3, haja: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = false
	p.amount = 24
	p.lifetime = elinaika
	p.direction = nopeus.normalized()
	p.spread = 50.0
	p.initial_velocity_min = nopeus.length() * 0.5
	p.initial_velocity_max = nopeus.length()
	p.gravity = Vector3(0, -0.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = haja * 0.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	# Pehmeä laikku kameraa kohti (ei kulmikasta palloa): pyöreä liukuväri keskeltä läpinäkyvään.
	var q := QuadMesh.new()
	q.size = Vector2.ONE * koko * 2.0
	p.mesh = q
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	var kuva := GradientTexture2D.new()
	kuva.gradient = g2
	kuva.fill = GradientTexture2D.FILL_RADIAL
	kuva.fill_from = Vector2(0.5, 0.5)
	kuva.fill_to = Vector2(1.0, 0.5)
	kuva.width = 64
	kuva.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.albedo_texture = kuva
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	add_child(p)
	return p


## Ruisjauhopussi (2 kg paperipussi, suu rullattu) laudan takana oikealla.
func _rakenna_jauhopussi() -> void:
	var pussi := Node3D.new()
	pussi.name = "Jauhopussi"
	pussi.position = Vector3(0.4, 0, -0.27)
	pussi.rotation.y = -0.25
	add_child(pussi)
	var paperi := _vari_mat(Color(0.78, 0.66, 0.46), 0.95)
	_osa(pussi, B.boxm(Vector3(0.11, 0.17, 0.07)), Vector3(0, 0.085, 0), paperi)
	_osa(pussi, B.boxm(Vector3(0.112, 0.07, 0.072)), Vector3(0, 0.075, 0), _vari_mat(Color(0.45, 0.27, 0.14), 0.9))  # ruskea vyö
	var rulla := _osa(pussi, B.cyl(0.016, 0.016, 0.108, 10), Vector3(0, 0.178, 0.004), paperi, Vector3(0, 0, PI / 2.0))
	rulla.scale = Vector3(1.0, 1.0, 1.6)
	var etiketti := Label3D.new()  # tuotteen painatus pussin kyljessä
	etiketti.text = "RUISJAUHO"
	etiketti.font_size = 22
	etiketti.pixel_size = 0.0007
	etiketti.modulate = Color(0.96, 0.9, 0.74)
	etiketti.outline_size = 0
	etiketti.position = Vector3(0, 0.082, 0.0365)
	pussi.add_child(etiketti)
	var kg := Label3D.new()
	kg.text = "2 kg"
	kg.font_size = 14
	kg.pixel_size = 0.0007
	kg.modulate = Color(0.3, 0.2, 0.12)
	kg.outline_size = 0
	kg.position = Vector3(0, 0.135, 0.0355)
	pussi.add_child(kg)


## Täytekulho: valkoinen emalikulho sinisellä reunalla, sisällä punaruskea peruna-puolukkatäyte.
func _rakenna_kulho() -> void:
	var kulho := Node3D.new()
	kulho.name = "Taytekulho"
	kulho.position = KULHO
	add_child(kulho)
	var r := KULHO_R
	var h := KULHO_H
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.5, 0.0), Vector2(r * 0.56, 0.004), Vector2(r * 0.9, h * 0.62),
		Vector2(r, h - 0.003), Vector2(r + 0.003, h), Vector2(r - 0.002, h + 0.001), Vector2(r - 0.005, h - 0.004),
		Vector2(r * 0.86, h * 0.62), Vector2(r * 0.52, 0.01), Vector2(0.0, 0.008)])
	var valk := Color(0.95, 0.94, 0.9)
	var sini := Color(0.13, 0.22, 0.5)
	var em := _vmat(0.25)
	_osa(kulho, _sorvi(prof, PackedColorArray([valk, valk, valk, valk, valk, sini, sini, valk, valk, valk, valk]), 32), Vector3.ZERO, em)
	# Täytteen pinta kulhossa: kumpuileva kiekko.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rt := r * 0.85
	var n := 20
	st.set_color(TAYTE)
	st.add_vertex(Vector3(0, 0.006, 0))
	for ring in 3:
		for j in n:
			var a := TAU * j / n
			var rr := rt * float(ring + 1) / 3.0
			st.set_color(TAYTE.lerp(Color(0.82, 0.6, 0.45), 0.3 * _kohina(j, 20 + ring)))
			st.add_vertex(Vector3(cos(a) * rr, 0.007 * _kohina(j, 40 + ring) * (0.0 if ring == 2 else 1.0), sin(a) * rr))
	for j in n:
		var j2 := (j + 1) % n
		st.add_index(0)
		st.add_index(1 + j)
		st.add_index(1 + j2)
		for ring in 2:
			var a0 := 1 + ring * n + j
			var a1 := 1 + ring * n + j2
			st.add_index(a0)
			st.add_index(a0 + n)
			st.add_index(a1)
			st.add_index(a1)
			st.add_index(a0 + n)
			st.add_index(a1 + n)
	st.generate_normals()
	_osa(kulho, st.commit(), Vector3(0, h * 0.62, 0), _taytemat())


## Uunipelti: musta emaloitu pelti matalalla reunalla ja leivinpaperi.
func _rakenna_pelti() -> void:
	_pelti = Node3D.new()
	_pelti.name = "Pelti"
	_pelti.position = PELTI
	add_child(_pelti)
	var musta := K.emali(Color(0.09, 0.09, 0.1))
	_osa(_pelti, B.boxm(Vector3(PELTI_KOKO.x, 0.004, PELTI_KOKO.y)), Vector3(0, 0.002, 0), musta)
	for s in [-1.0, 1.0]:
		_osa(_pelti, B.boxm(Vector3(PELTI_KOKO.x, 0.016, 0.006)), Vector3(0, 0.008, s * (PELTI_KOKO.y / 2.0 - 0.003)), musta)
		_osa(_pelti, B.boxm(Vector3(0.006, 0.016, PELTI_KOKO.y)), Vector3(s * (PELTI_KOKO.x / 2.0 - 0.003), 0.008, 0), musta)
	_osa(_pelti, B.boxm(Vector3(PELTI_KOKO.x - 0.03, 0.0012, PELTI_KOKO.y - 0.026)), Vector3(0, PELTI_Y - 0.0007, 0),
		_vari_mat(Color(0.9, 0.86, 0.76), 0.6))


## Voisula pienessä kasarissa ja suti (puuvarsi, peltihela ja harjakset).
func _rakenna_voi() -> void:
	_kasari = Node3D.new()
	_kasari.name = "Voikasari"
	_kasari.position = KASARI
	_kasari.rotation.y = -2.36  # varsi taakse oikealle, pois pellin päältä
	add_child(_kasari)
	var r := 0.05
	var h := 0.045
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r + 0.002, h), Vector2(r - 0.002, h), Vector2(r - 0.003, 0.004),
		Vector2(0.0, 0.004)])
	_osa(_kasari, _sorvi(prof, PackedColorArray(), 24), Vector3.ZERO, K.rosteri(Color(0.74, 0.75, 0.77)))
	_osa(_kasari, B.cyl(r - 0.004, r - 0.004, 0.002, 24), Vector3(0, h * 0.55, 0), _vari_mat(Color(0.96, 0.8, 0.28), 0.18))
	_osa(_kasari, B.boxm(Vector3(0.11, 0.008, 0.016)), Vector3(-r - 0.05, h - 0.008, 0), _vari_mat(Color(0.1, 0.1, 0.1), 0.6))
	_kasari.visible = false
	_suti = Node3D.new()
	_suti.name = "Suti"
	add_child(_suti)
	_osa(_suti, B.cyl(0.0045, 0.0055, 0.175, 10), Vector3(0, 0.0225, 0), K.puu(Color(0.78, 0.6, 0.36), 1, 0.4))
	_osa(_suti, B.boxm(Vector3(0.022, 0.014, 0.008)), Vector3(0, -0.07, 0), K.rosteri(Color(0.78, 0.78, 0.8)))
	var harjas := _osa(_suti, B.boxm(Vector3(0.024, 0.03, 0.007)), Vector3(0, -0.092, 0), _vari_mat(Color(0.88, 0.76, 0.42), 0.5))
	harjas.name = "Harjakset"
	_suti.visible = false


# --- Hahmo ja kädet ------------------------------------------------------------------------------------------------

func _rakenna_hahmo() -> void:
	_ch = Looks.make(self, player_look if not player_look.is_empty() else Looks.player())
	_ch.play("Idle", 0.0)
	_ch.refresh_pose()
	_olka0 = (_ch.bone_position("upperarm_l") + _ch.bone_position("upperarm_r")) / 2.0
	_olka_r = _ch.bone_position("upperarm_r") - _olka0
	_l1 = _ch.bone_position("upperarm_r").distance_to(_ch.bone_position("lowerarm_r"))
	_l2 = _ch.bone_position("lowerarm_r").distance_to(_ch.bone_position("hand_r"))
	_kasivarsi = _l1 + _l2
	var sk: Skeleton3D = _ch.skeleton
	var ih := sk.find_bone("hand_r")
	var im := sk.find_bone("middle_01_r")
	if ih >= 0 and im >= 0:
		var gh := sk.get_bone_global_pose(ih)
		_kasi_y = (gh.basis.orthonormalized().inverse() * (sk.get_bone_global_pose(im).origin - gh.origin)).normalized()
	var g := Ote.pinch_fit(_ch, "_r", 0.004, PINCH)
	if not g.is_empty():
		# Käden luu esineen kehyksestä: R = E * rb^-1, P = E.origin - R * c (ja toisin päin työkalulle kädestä).
		_ote = {"rots": g.rots, "rb": (g.obj_basis as Basis).orthonormalized(), "c": (g.center as Vector3) * float(g.scale)}
	_lepo[_lusikka] = _ratkaise_ote(KULHO + Vector3(0.022, 0.035, 0.023), LUSIKKA_KARKI, LUSIKKA_OTE, 0.92, 0.35, SILMA_TAYTE)
	_lepo[_suti] = _ratkaise_ote(KASARI + Vector3(0.01, 0.012, 0.009), SUTI_KARKI, SUTI_OTE, 0.75, 0.3, SILMA_VOITELU)
	_lusikka.transform = _lepo[_lusikka].xf
	_suti.transform = _lepo[_suti].xf


## Runko silmän alle (minäkuva): hartiat silmän alla ja takana, vartalo etunojassa lantio taaempana. Pää ja reidet
## piiloon (kaula rintakehän sisään, ettei kauluksen aukko tule katseen eteen), kuten laituri_game.gd.
func _aseta_hahmo() -> void:
	var b := Basis(Vector3.RIGHT, -_noja)
	_ch.transform = Transform3D(b, _silma + HARTIAT - b * _olka0)
	var sk: Skeleton3D = _ch.skeleton
	for luu: String in ["neck_01", "thigh_l", "thigh_r"]:
		var i := sk.find_bone(luu)
		if i < 0:
			continue
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		if luu == "neck_01":
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * -0.4)


## Käden tavoite: avoin kämmen pisteeseen p (pelin avaruus, piste kämmenen keskellä), sormet suuntaan sormet ja kämmen
## suuntaan sisaan. nopeus = kuinka nopeasti käsi hakeutuu tavoitteeseen (1/s).
func _kammen(lr: String, p: Vector3, sormet: Vector3, sisaan: Vector3, avoin := 0.8, nopeus := 30.0) -> void:
	var fw := sormet.normalized()
	var cb := _ch.transform.basis
	var b := cb * Pose.palm_basis(_ch, lr, cb.inverse() * fw, cb.inverse() * sisaan.normalized())
	_tav[lr] = {"xf": Transform3D(b.orthonormalized(), p - fw * 0.075), "avoin": avoin, "nopeus": nopeus}


## Oikean käden tavoite pinsettiotteessa: ohut varsi (kehyksen +Y) sormenpäiden välissä kohdassa e.origin. kaanto (rad):
## varsi on kääntynyt otteessa yläpää ranteeseen päin (käden kehys = e käännettynä takaisin). kiinni 0..1: sormien
## koukistus lepoasennosta täyteen otteeseen (nipistys).
func _pinsetti(e: Transform3D, kiinni := 1.0, nopeus := 30.0, kaanto := 0.0) -> void:
	if _ote.is_empty():
		return
	var r := (e.basis * Basis(Vector3.RIGHT, kaanto)).orthonormalized() * (_ote.rb as Basis).inverse()
	_tav["_r"] = {"xf": Transform3D(r, e.origin - r * (_ote.c as Vector3)), "kiinni": kiinni, "nopeus": nopeus, "kaanto": kaanto}


static func _suunta(v: Vector3) -> float:  # kulma pystyakselin ympäri (+Z = 0)
	return atan2(v.x, v.z)


## Kyynärvarren suunta (kyynärpää -> ranne), kun ranne on kohdassa ranne ja silmä kohdassa silma: sama kahden luun ratkaisu
## ja kyynärpään vihje kuin IK:ssa (_sovita_kadet), olkapää silmän alla ja runko kurottaa, jos käsi ei muuten yletä.
func _kyynarvarsi(lr: String, ranne: Vector3, silma: Vector3, kv := KYYNAR) -> Vector3:
	var s := -1.0 if lr == "_l" else 1.0
	var olka := silma + HARTIAT + Basis(Vector3.RIGHT, -_noja) * (_olka_r * Vector3(s, 1, 1))
	var d := ranne - olka
	if d.length() > _kasivarsi * 0.96:
		olka += d.normalized() * (d.length() - _kasivarsi * 0.96)
		d = ranne - olka
	var dir := d.normalized()
	var pole := d * 0.5 + kv * Vector3(s, 1, 1)
	var taive := (pole - dir * pole.dot(dir)).normalized()
	var dd := clampf(d.length(), 0.01, (_l1 + _l2) * 0.999)
	var ca := clampf((_l1 * _l1 + dd * dd - _l2 * _l2) / (2.0 * _l1 * dd), -1.0, 1.0)
	return (ranne - (olka + dir * ca * _l1 + taive * sqrt(1.0 - ca * ca) * _l1)).normalized()


## Työkalun (varsi +Y, työpää kohdassa karki_y, ote kohdassa ote_y varren suunnassa) asento, kun työpää on kohdassa karki
## ja varsi kallistuu taakse (rad, yläpää ranteeseen päin) ja sivulle (rad, oikealle), sekä käden asento siihen:
## {"xf": työkalun muunnos, "kaanto": varren kääntö otteessa (rad)}. Käden suunta ratkaistaan kyynärvarresta (sama kahden
## luun ratkaisu kuin IK:ssa, olkapää silmän alta): käsi jatkaa kyynärvartta (RANNE_NOUSU). Kiinteällä suunnalla ranne taipuisi sivulle yli liikeratansa, kun käsi käy kulholla tai pellillä, ja jos käsi
## kallistuisi varren mukana, ranne ojentuisi 100° (mitattu), kun lusikka on levitettäessä lähes vaakasuorassa.
func _ratkaise_ote(karki: Vector3, karki_y: float, ote_y: float, taakse: float, sivulle := 0.0, silma := Vector3.INF) -> Dictionary:
	var kulma := _suunta(SORMET_R)
	var h := clampf(0.0, taakse - KAANTO_MAX, taakse - KAANTO_MIN)
	var sil := _silma if silma == Vector3.INF else silma
	var tb := Basis()
	for _i in 5:
		var runko := Basis(Vector3.UP, kulma) * Basis(Vector3(0, 0, 1), sivulle)
		tb = runko * Basis(Vector3.RIGHT, -taakse)
		if _ote.is_empty():
			break
		var r := runko * Basis(Vector3.RIGHT, -h) * (_ote.rb as Basis).inverse()
		var ranne := karki + tb * Vector3(0, ote_y - karki_y, 0) - r * (_ote.c as Vector3)
		var f := _kyynarvarsi("_r", ranne, sil)
		var kd := r * _kasi_y
		kulma += wrapf(_suunta(f) - _suunta(kd), -PI, PI)
		h = clampf(h + asin(clampf(f.y, -1.0, 1.0)) + RANNE_NOUSU - asin(clampf(kd.y, -1.0, 1.0)), taakse - KAANTO_MAX, taakse - KAANTO_MIN)
	return {"xf": Transform3D(tb, karki - tb * Vector3(0, karki_y, 0)), "kaanto": taakse - h}


## Oikea käsi työkaluun: kädessä oleva työkalu viedään asentoon haluttu; muuten käsi hakee sen lepopaikalta (ja laskee
## ensin toisen työkalun pois). Työkalu seuraa kättä (_sovita_kadet), ei toisin päin.
func _tyokaluun(tool: Node3D, ote_y: float, haluttu: Dictionary) -> void:
	var off := Transform3D(Basis(), Vector3(0, ote_y, 0))
	if _pidossa == tool and not haluttu.is_empty():
		_pinsetti((haluttu.xf as Transform3D) * off, 1.0, lerpf(9.0, 30.0, clampf(_pito_t / 0.4, 0.0, 1.0)), float(haluttu.kaanto))
		return
	if _pidossa != null:
		_laske()
		return
	_pinsetti((_lepo[tool].xf as Transform3D) * off, 0.45, 9.0, float(_lepo[tool].kaanto))
	if not _ote.is_empty() and _kasi.has("_r") and (_kasi["_r"] as Transform3D).origin.distance_to((_tav["_r"].xf as Transform3D).origin) < 0.012:
		_pidossa = tool
		_pidossa_y = ote_y
		_pito_t = 0.0
		Sfx.nappi("poiminta", -8.0)


## Kädessä oleva työkalu takaisin lepopaikalleen; true, kun käsi on tyhjä.
func _laske() -> bool:
	if _pidossa == null:
		return true
	_pinsetti((_lepo[_pidossa].xf as Transform3D) * Transform3D(Basis(), Vector3(0, _pidossa_y, 0)), 1.0, 9.0, float(_lepo[_pidossa].kaanto))
	if _kasi.has("_r") and (_kasi["_r"] as Transform3D).origin.distance_to((_tav["_r"].xf as Transform3D).origin) < 0.012:
		_pidossa.transform = _lepo[_pidossa].xf
		_pidossa = null
		Sfx.play("cloth", -14.0)
	return false


## Pulikan säde kohdassa dx sen keskeltä (kapenee päitä kohti).
func _pul_sade(dx: float) -> float:
	return lerpf(0.0095, PUL_R, sin(clampf(dx / PUL_L + 0.5, 0.0, 1.0) * PI))


## Molemmat kämmenet pulikan päälle: kämmenen korkeus sovitetaan pulikan pintaan paistetusta verkosta (_sovita_pintaan).
func _kadet_pulikalle(nopeus: float) -> void:
	for s: float in [-1.0, 1.0]:
		var lr := "_l" if s < 0.0 else "_r"
		var px := _pul_p.x + s * PUL_OTE
		var ylos := _pul_sade(s * PUL_OTE) + float(_nosto.get("pulikka" + lr, 0.012))
		_kammen(lr, Vector3(px, _pul_p.y + ylos, _pul_p.z + _kammen_z), Vector3(-s * 0.14, 0.03, -1.0), Vector3(0, -1, 0.05), 0.75, nopeus)
		_sovita_pintaan("pulikka" + lr, lr, func(q: Vector3) -> float:
			return _pul_p.y + _pul_sade(q.x - _pul_p.x) if absf(q.z - _pul_p.z) < 0.007 and absf(q.x - px) < 0.05 else -INF)


## Kämmen lepäämään tasolle kohtaan p (y = tason pinta): korkeus sovitetaan paistetusta verkosta.
func _kammen_lepoon(lr: String, p: Vector3, sormet: Vector3, nopeus := 9.0) -> void:
	var q := p + Vector3(0, float(_nosto.get("lepo" + lr, 0.022)), 0)
	var fw := sormet.normalized()
	for _i in 3:  # sormet kyynärvarren jatkeeksi ylhäältä katsoen (sormet = alkuarvaus): ranne ei taivu sivulle
		var f := _kyynarvarsi(lr, q - fw * 0.075, _silma)
		f.y = 0.0
		if f.length() > 0.1:
			fw = f.normalized()
	_kammen(lr, q, fw, Vector3.DOWN, 0.6, nopeus)
	_sovita_pintaan("lepo" + lr, lr, func(q: Vector3) -> float:
		return p.y if Vector2(q.x - p.x, q.z - p.z).length() < 0.12 else -INF)


## Mittaa käden pinnan (paistettu verkko) pienimmän raon pintaan ja korjaa asennon nostoa (_nosto[avain]), kunnes rako on
## noin 1,5 mm: luun ja ihon väli vaihtelee hahmon ja asennon mukaan, joten korkeutta ei arvata. pinta(q) = pinnan korkeus
## pisteen q kohdalla tai -INF. Mitataan vain, kun käsi on perillä (asento ei muutu) ja enintään 12 kertaa avainta kohti.
func _sovita_pintaan(avain: String, lr: String, pinta: Callable) -> void:
	var n := int(_sovitettu.get(avain, 0))
	if n >= 12 or not _tav[lr].has("xf") or not _kasi.has(lr) \
			or (_kasi[lr] as Transform3D).origin.distance_to((_tav[lr].xf as Transform3D).origin) > 0.004:
		return
	if not _luut.has(lr):
		var l: Array = []
		for i in _ch.skeleton.get_bone_count():
			var nimi: String = _ch.skeleton.get_bone_name(i)
			if nimi.ends_with(lr) and (nimi.begins_with("hand") or nimi.begins_with("index") or nimi.begins_with("middle")
					or nimi.begins_with("ring") or nimi.begins_with("pinky") or nimi.begins_with("thumb")):
				l.append(nimi)
		_luut[lr] = l
	var pts := Pose.limb_points(_ch, self, _luut[lr], 1)
	if pts.is_empty():
		_sovitettu[avain] = 99  # ei näyttöä (headless): oletusnosto
		return
	var rako := INF
	for q in pts:
		var y: float = pinta.call(q)
		if y > -INF:
			rako = minf(rako, q.y - y)
	if rako == INF:
		return
	_sovitettu[avain] = n + 1
	_nosto[avain] = clampf(float(_nosto.get(avain, 0.015)) + (0.0015 - rako) * 0.8, -0.02, 0.05)


## Käsien tavoitteet vaiheen mukaan (pelin avaruus). Itse liike, kurotus ja IK: _sovita_kadet.
func _kadet(delta: float) -> void:
	_aseta_hahmo()
	_pito_t += delta
	var hidas := lerpf(8.0, 30.0, clampf(_t / 0.6, 0.0, 1.0))  # vaiheen alussa käsi siirtyy rauhassa, sitten seuraa tarkasti
	var vas_lepo := Vector3(-0.2, YL, 0.09)
	match _phase:
		"alku", "kaulinta":
			if _pidossa != null:
				_laske()
				_kammen_lepoon("_l", vas_lepo, Vector3(0.25, 0, -1.0))
			else:
				_kadet_pulikalle(hidas)
		"tayte":
			if not _pulikka_levossa:
				_kadet_pulikalle(30.0)
			else:
				_tyokaluun(_lusikka, LUSIKKA_OTE, _lus_xf)
				_kammen_lepoon("_l", vas_lepo, Vector3(0.25, 0, -1.0))
		"nypyt":
			var keski: Vector3 = (_nyt.n as Node3D).position
			_kammen_lepoon("_l", Vector3(keski.x - _keskisade(_nyt) - 0.15, YL, keski.z + 0.11), Vector3(0.25, 0, -0.97))
			if _laske():
				var kiinni := clampf(1.0 - _nyppy_t * 3.0, 0.0, 1.0) * 0.4 + 0.6
				var o := _ratkaise_ote(_kasi_r, 0.0, 0.0, 0.25, 0.15)
				_pinsetti(o.xf, kiinni, hidas, float(o.kaanto))
		"siirto":
			var pp := _pp(_nyt)
			var r := _keskisade(_nyt) - REUNA
			for s: float in [-1.0, 1.0]:
				var lr := "_l" if s < 0.0 else "_r"
				if _t < 1.15:  # rönttönen kämmenten välissä: kämmenet toisiaan kohti, sormet eteen reunan viertä
					_kammen(lr, pp + Vector3(s * (r + 0.03), 0.022, 0.035), Vector3(-s * 0.3, -0.12, -0.95), Vector3(-s, 0.2, 0), 0.82,
						12.0 if _t < 0.35 else 60.0)
				else:
					_kammen_lepoon(lr, pp + Vector3(s * 0.2, -PELTI_Y, 0.19), Vector3(-s * 0.25, 0, -1.0))
		"uuniin", "paisto", "uunista":
			_kadet_uuni()
		"voitelu":
			_tyokaluun(_suti, SUTI_OTE, _suti_xf)
			_kammen_lepoon("_l", PELTI + Vector3(-0.3, 0, 0.2), Vector3(0.25, 0, -1.0))  # vasen käsi tasolla pellin vieressä
		"valmis":
			_laske()
			_kammen_lepoon("_l", PELTI + Vector3(-0.3, 0, 0.2), Vector3(0.25, 0, -1.0))
	_sovita_kadet(delta)


## Uunin luukulla: oikea käsi luukun kahvan alla (kämmen luukkua vasten, sormet kahvan suuntaan), vasen polvella.
func _kadet_uuni() -> void:
	if uuni.is_empty():
		return
	var luukku: Node3D = uuni.luukku
	var kahva := to_local(luukku.to_global(uuni.kahva as Vector3)) + Vector3(KAHVA_X, 0, 0)  # oikean olkapään edestä
	if _tanko.is_empty():
		var sade := float(uuni.get("kahva_r", 0.011))
		var o := {"oblique": 0.12, "sivuava": true}
		_tanko = Ote.solve(_ch, "_r", sade, o, Ote.fit(_ch, "_r", sade, o))
	if _tanko.is_empty():
		return
	# Alaote kahvan tangosta: kämmen tangon alla ylöspäin, sormet koukussa tangon ympäri luukun ja tangon väliin. Tanko on
	# lieriö, joten käsi pysyy samassa asennossa luukun kääntyessä (ote kiertyy tangon ympäri) eikä ranne väänny luukun
	# mukana; alaote mahtuu tangolle sekä luukun ollessa kiinni (luukku tangon takana) että auki (luukku tangon yllä).
	var inv := _ch.transform.affine_inverse()
	var k: Transform3D = _ch.transform * Ote.kasi(_tanko, inv * kahva, inv.basis * Vector3.RIGHT, inv.basis * Vector3(0, 1, -0.25),
		inv.basis * Vector3(-0.1, 0.15, -1.0))
	var w := smoothstep(0.0, 1.0, _kasi_kahvalla)
	# Lepo: käsi kyljen edessä peukalo ylhäällä (kuvan alapuolella); ote kääntyy kämmen ylös vasta kahvalle noustessa.
	_kammen("_r", _silma + Vector3(0.27, -0.5, -0.12), Vector3(0.0, -0.3, -1.0), Vector3(-1.0, 0.15, 0.0), 0.5, 34.0)
	var l: Transform3D = _tav["_r"].xf
	k = Transform3D(Basis(l.basis.get_rotation_quaternion().slerp(k.basis.get_rotation_quaternion(), w)), l.origin.lerp(k.origin, w))
	_tav["_r"] = {"xf": k, "kiinni": w, "rots": _tanko.rots, "ote": "tanko", "nopeus": 34.0, "kyynar": KYYNAR_UUNI}
	# Vasen käsi polvella: paikka vartalon mukana (olkapäästä), ettei kurotus vedä kättä olkapään liikeradan yli.
	_kammen("_l", _ch.transform * _ch.bone_position("upperarm_l") + Vector3(-0.04, -0.3, -0.24), Vector3(0.2, -0.3, -1.0), Vector3.DOWN, 0.5, 30.0)
	_tav["_l"]["runko"] = true
	_tav["_l"]["asento"] = 0.0  # kuvan ulkopuolella: ranne saa asettua käsivarren mukaan


## Kädet tavoitteisiin: pehmeä siirtymä asennosta toiseen (käden luun paikka ja kierto), runko kurottaa, jos käsivarsi ei
## yletä, IK ja sormet. Kädessä oleva työkalu asetetaan käden mukaan.
func _sovita_kadet(delta: float) -> void:
	var inv := _ch.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var t: Dictionary = _tav[lr]
		if not t.has("xf"):
			continue
		var kohde: Transform3D = t.xf
		if not _kasi.has(lr):
			_kasi[lr] = kohde
		var nyt: Transform3D = _kasi[lr]
		var k := 1.0 - exp(-delta * float(t.nopeus))
		_kasi[lr] = Transform3D(nyt.basis.slerp(kohde.basis, k).orthonormalized(), nyt.origin.lerp(kohde.origin, k))
		if lr == "_r" and t.has("kaanto"):
			_kaanto = lerpf(_kaanto, float(t.kaanto), k)
	var lepo := _ch.position
	for kierros in 2:  # runko painuu kohti kättä, joka ei muuten yletä (ks. laituri_game.gd _kurkota)
		for lr: String in ["_l", "_r"]:
			if not _kasi.has(lr) or (_tav[lr] as Dictionary).get("runko", false):
				continue
			var olka: Vector3 = _ch.transform * _ch.bone_position("upperarm" + lr)
			var d: Vector3 = (_kasi[lr] as Transform3D).origin - olka
			var yli := d.length() - _kasivarsi * 0.96
			if yli > 0.0:
				_ch.position += d.normalized() * yli
	# Silmä nojaa rungon mukana (pehmeästi): kurottaessa oma rinta ei nouse kuvan alareunaan.
	_nojaus = _nojaus.lerp(_ch.position - lepo, 1.0 - exp(-delta * 4.0))
	inv = _ch.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		if not _kasi.has(lr):
			continue
		var s := -1.0 if lr == "_l" else 1.0
		var x: Transform3D = _kasi[lr]
		var olka: Vector3 = _ch.transform * _ch.bone_position("upperarm" + lr)
		var t: Dictionary = _tav[lr]
		if t.get("runko", false):  # paikka annettu vartalon suhteen: kulkee kurotuksen mukana
			x.origin += _ch.position - lepo
		_ik_kohde[lr] = x.origin
		var kv: Vector3 = t.get("kyynar", KYYNAR)  # kyynärpää ulos sivulle ja hieman alas
		var kyynar := (olka + x.origin) / 2.0 + Vector3(s * kv.x, kv.y, kv.z)
		_ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * x.origin, inv * kyynar)
		_ch.set_ik_orient("arm" + lr, (inv.basis * x.basis).orthonormalized(), float(t.get("asento", 1.0)))
		# Kyynärpää saranan tasoon: muuten nivelrajat oikaisevat kyynärvarren sivutaivutuksen ja ranne jää ohi kohteesta.
		_ch.ik_sarana["arm" + lr] = 1.0
		if t.has("kiinni"):
			var q := snappedf(float(t.kiinni), 0.04)
			var rots: Dictionary = t.get("rots", _ote.get("rots", {}))
			var avain := "%s %.2f" % [t.get("ote", "pinsetti"), q]
			_ch.set_open_hand(lr, 0.0)
			if _sormet.get(lr) != avain:
				_sormet[lr] = avain
				_ch.set_grip(lr, Ote.osittain(_ch, rots, q) if q < 0.999 else rots)
		else:
			if _ch.has_grip(lr):
				_ch.clear_grip(lr)
			_sormet.erase(lr)
			_ch.set_open_hand(lr, float(t.get("avoin", 0.7)))
	if _pidossa != null and not _ote.is_empty() and _kasi.has("_r"):
		var x: Transform3D = _kasi["_r"]
		var e := Transform3D(x.basis * (_ote.rb as Basis) * Basis(Vector3.RIGHT, -_kaanto), x.origin + x.basis * (_ote.c as Vector3))
		_pidossa.transform = e * Transform3D(Basis(), Vector3(0, -_pidossa_y, 0))


var _kasi_kahvalla := 0.0
var _noja := NOJA  # vartalon etunoja (rad): tasolla kumarassa, uunin edessä kyykyssä selkä suorempana
var _nojaus := Vector3.ZERO
var _kasivarsi := 0.55
var _ote: Dictionary = {}  # pinsettiote: {"rots", "rb", "c"}
var _tanko: Dictionary = {}  # uunin luukun kahvan tanko-ote (Ote.solve)
var _tav := {"_l": {}, "_r": {}}  # käsien tavoitteet tälle ruudulle
var _kasi := {}  # käden luun pehmennetty muunnos pelin avaruudessa: lr -> Transform3D
var _ik_kohde := {}  # ranteen paikka, johon IK tällä ruudulla vei käden (testit): lr -> Vector3
var _sormet := {}  # asetettu sormiote: lr -> kiinni
var _nosto := {}  # asennon korkeuskorjaus paistetusta verkosta: avain -> m
var _sovitettu := {}
var _luut := {}
var _lepo := {}  # työkalun lepopaikka: Node3D -> Transform3D
var _pidossa: Node3D  # oikeassa kädessä oleva työkalu
var _pidossa_y := 0.0
var _pito_t := 9.0
var _pulikka_levossa := true
var _lus_xf := {}  # lusikan ja sudin tavoite: {"xf", "kaanto"} (_ratkaise_ote)
var _suti_xf := {}


# --- Käyttöliittymä ------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_c.draw.connect(_draw_hud)
	_hud_c.gui_input.connect(_gui)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)
	_raw = get_viewport().get_visible_rect().size * Vector2(0.5, 0.6)


func _gui(ev: InputEvent) -> void:
	if autopilot:
		return
	if ev is InputEventMouse:
		_raw = (ev as InputEventMouse).position
		_lmb = ((ev as InputEventMouse).button_mask & (1 << (Settings.hiiren("interact") - 1))) != 0
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == Settings.hiiren("interact"):
		_klikit.append((ev as InputEventMouseButton).position)


func _sano(avain: String, t := 2.6) -> void:
	_say = KERRONTA.get(avain, avain)
	_say_t = t
	comment.emit(_say)


func _huuda(laji: String, tod := 1.0, tarkea := false) -> void:
	_huutelu.huutelijat = huutelijat
	_huutelu.huuda(laji, tod, tarkea)


## Kursorin kohta pelin avaruudessa tasolla y (säde kamerasta kursorin läpi).
func _tasolla(ruutu: Vector2, y: float) -> Vector3:
	var o := to_local(_cam.project_ray_origin(ruutu))
	var d := global_transform.basis.inverse() * _cam.project_ray_normal(ruutu)
	if absf(d.y) < 0.001:
		return Vector3(o.x, y, o.z)
	var k := (y - o.y) / d.y
	return o + d * k


func _ruudulla(p: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(p))


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	var esteet: Array = []
	if _phase in ["kaulinta", "tayte", "nypyt", "siirto", "voitelu"]:
		MG.box(ci, Rect2(20, 14, 330, 82), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_string(f, Vector2(34, 40), "RÖNTTÖNEN", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		for i in MAARA:
			var c := Vector2(200 + i * 42, 33)
			ci.draw_circle(c, 14, Color(0.02, 0.02, 0.02, 0.8))
			ci.draw_circle(c, 11, Color(0.86, 0.6, 0.3) if i < _valmiit.size() else (Color(0.62, 0.5, 0.36) if i == _nro and _phase != "voitelu" else Color(0.3, 0.3, 0.3)))
		var rivi := ""
		match _phase:
			"kaulinta":
				rivi = "kaulinta: paksuus %.1f mm" % (_paksuus(_nyt) * 1000.0)
			"tayte":
				rivi = "täyte: lusikallisia %d / %d" % [_nokareita, NOKAREITA] if _nokareita < NOKAREITA else "täyte: tasaisuus %d %%" % roundi(_peitto * 100.0)
			"nypyt":
				rivi = "rypyt %d / %d" % [_rypytetty(), NYPYT]
			"siirto":
				rivi = "pellille"
			"voitelu":
				rivi = "voisula %d %%" % roundi(_voi_osuus() * 100.0)
		ci.draw_string(f, Vector2(34, 78), rivi, HORIZONTAL_ALIGNMENT_LEFT, 300, 18, vaalea)
	if _phase == "kaulinta":
		# Paksuusmittari: ylhäällä paksu, alas ohuemmaksi; vihreä alue = sopiva, punainen = repeää.
		var r := Rect2(s.x - 110, s.y * 0.28, 40, 280)
		MG.box(ci, Rect2(r.position.x - 26, r.position.y - 8, r.size.x + 52, r.size.y + 46), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_rect(r, Color(0.22, 0.22, 0.24))
		var u := func(rad: float) -> float: return clampf(inverse_lerp(R0, R_REPEAA + 0.006, rad), 0.0, 1.0)
		var y0: float = r.position.y + r.size.y * float(u.call(R_OK.x))
		var y1: float = r.position.y + r.size.y * float(u.call(R_OK.y))
		ci.draw_rect(Rect2(r.position.x, y0, r.size.x, y1 - y0), Color(0.3, 0.8, 0.35))
		var yr: float = r.position.y + r.size.y * float(u.call(R_REPEAA))
		ci.draw_rect(Rect2(r.position.x, yr, r.size.x, r.end.y - yr), Color(0.85, 0.2, 0.15))
		var yn: float = r.position.y + r.size.y * float(u.call(_keskisade(_nyt)))
		ci.draw_rect(Rect2(r.position.x - 6, yn - 3, r.size.x + 12, 6), Color(1, 1, 1))
		ci.draw_string(f, Vector2(r.position.x - 26, r.end.y + 28), "PAKSUUS", HORIZONTAL_ALIGNMENT_CENTER, 92, 16, vaalea)
		esteet.append(Rect2(r.position.x - 26, r.position.y - 8, r.size.x + 52, r.size.y + 46))
	if _phase == "nypyt" and not _nyt.is_empty():
		for k in NYPYT:
			if float((_nyt.p_k as PackedFloat32Array)[k]) > 0.0:
				continue
			var q := _ruudulla(_nypyn_paikka(k))
			var lahella := _osoitin.distance_to(_nypyn_paikka(k)) < NYPPY_OSUMA
			ci.draw_arc(q, 13.0 if lahella else 10.0, 0.0, TAU, 20, Color(1, 1, 1, 0.95 if lahella else 0.6), 2.5 if lahella else 1.8, true)
	if _phase == "voitelu":
		for d: Dictionary in _valmiit:
			var q := _ruudulla(_pp(d) + Vector3(0, 0.03, -0.085))
			var w := 54.0
			ci.draw_rect(Rect2(q.x - w / 2.0 - 2, q.y - 6, w + 4, 10), Color(0.05, 0.04, 0.03, 0.75))
			ci.draw_rect(Rect2(q.x - w / 2.0, q.y - 4, w * clampf(float(d.voi), 0.0, 1.0), 6), Color(0.98, 0.82, 0.3))
	if _say_t > 0.0:  # kerronta ylärivissä tilalaatikon vieressä
		var w := 560.0
		MG.box(ci, Rect2(370, 14, w, 50), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2(370, 46), _say, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
	if _huutelu.nakyy():
		if not _nyt.is_empty() and _phase in ["kaulinta", "tayte", "nypyt"]:
			var c: Vector3 = (_nyt.n as Node3D).position
			var r := maxf(_keskisade(_nyt), 0.06) + 0.03
			esteet.append(Huutelu.este(_cam, [to_global(c + Vector3(r, 0, 0)), to_global(c - Vector3(r, 0, 0)), to_global(c + Vector3(0, 0, r)),
				to_global(c - Vector3(0, 0, r))], 16.0, s))
		if _phase == "tayte":
			esteet.append(Huutelu.este(_cam, [to_global(KULHO + Vector3(KULHO_R, KULHO_H, 0)), to_global(KULHO - Vector3(KULHO_R, 0, 0)),
				to_global(KULHO + Vector3(0, 0, KULHO_R)), to_global(KULHO - Vector3(0, 0, KULHO_R))], 12.0, s))
		if _phase in ["voitelu", "valmis", "siirto"]:
			for d: Dictionary in _valmiit:
				var c := _pp(d)
				# Rypytetty reuna ja voitelun mittari rönttösen takana kuuluvat esteeseen.
				esteet.append(Huutelu.este(_cam, [to_global(c + Vector3(0.09, 0, 0)), to_global(c - Vector3(0.09, 0, 0)),
					to_global(c + Vector3(0, 0, 0.09)), to_global(c + Vector3(0, 0.03, -0.1))], 8.0, s))
		_huutelu.piirra(ci, _cam, esteet, _phase)


## Rönttösen paikka pelin avaruudessa (pellillä se on pellin lapsi).
func _pp(d: Dictionary) -> Vector3:
	return to_local((d.n as Node3D).global_position)


func _rypytetty() -> int:
	var n := 0
	for v: float in (_nyt.p_k as PackedFloat32Array):
		if v > 0.0:
			n += 1
	return n


func _voi_osuus() -> float:
	var v := 0.0
	for d: Dictionary in _valmiit:
		v += clampf(float(d.voi), 0.0, 1.0)
	return v / maxf(1.0, float(_valmiit.size()))


# --- Kulku ---------------------------------------------------------------------------------------------------------

func _uusi_piiras() -> void:
	var n := Node3D.new()
	n.name = "Ronttonen%d" % _nro
	n.position = TYO
	add_child(n)
	var mat := _taikinamat()
	var tmat := _taytemat()
	var sade := PackedFloat32Array()
	sade.resize(NA)
	for j in NA:
		sade[j] = R0 * (0.97 + 0.06 * _kohina(j, _nro + 11))
	var p := PackedFloat32Array()
	p.resize(NYPYT)
	var pk := PackedFloat32Array()
	pk.resize(NYPYT)
	var h := PackedFloat32Array()
	h.resize(1 + NR * NS)
	_nyt = {"n": n, "sade": sade, "p": p, "p_k": pk, "h": h, "rf": 0.05, "kulma": 0.0, "paisto": 0.0, "voi": 0.0, "mat": mat, "tmat": tmat}
	_nyt["kuori"] = _osa(n, null, Vector3.ZERO, mat)
	_nyt["tayte"] = _osa(n, null, Vector3.ZERO, tmat)
	_paivita(_nyt)
	_osat = {"repeamat": 0, "pyoreys": 1.0, "paksuus": 1.0, "tasaisuus": 1.0, "rypyt": []}
	_nokareita = 0
	_lusikassa = false
	_lus_tila = ""
	_peitto = 0.0
	_irti_t = 0.0
	_sopiva_sanottu = false
	_ohut_sanottu = false


func _vaihe(p: String) -> void:
	_phase = p
	_t = 0.0
	_klikit.clear()
	_kasari.visible = p in ["voitelu", "valmis"]
	_suti.visible = _kasari.visible
	var f := Lopetus.cap()
	var h := Settings.cap("interact", "Hiiri vasen")
	match p:
		"alku":
			_sano("alku", 3.0)
			_keys.set_text("%s lopeta" % f)
		"kaulinta":
			_silma_k = SILMA
			_katse_k = KATSE
			_sano("kaulinta")
			_keys.set_text("%s pidä pohjassa ja kauli edestakaisin   %s lopeta" % [h, f])
			if _nro == 0:
				_huuda("alku")
			else:
				_huuda("kaulinta", 0.5)
		"tayte":
			_silma_k = SILMA_TAYTE
			_katse_k = KATSE + Vector3(0.19, 0, 0.02)
			_lus_p = (_lepo[_lusikka].xf as Transform3D) * Vector3(0, LUSIKKA_KARKI, 0)
			_lus_taakse = 0.92
			_lus_xf = _lepo[_lusikka]
			_sano("tayte")
			_keys.set_text("%s kulho: ota täytettä, kuori: pudota – pidä pohjassa: levitä   %s lopeta" % [h, f])
			_huuda("tayte", 0.6)
		"nypyt":
			_silma_k = TYO + Vector3(0.02, 0.4, 0.25)
			_katse_k = TYO + Vector3(0.0, 0.0, -0.01)
			_kasi_r = TYO + Vector3(0.1, 0.05, 0.08)
			_nyppy_t = 9.0
			_sano("nypyt")
			_keys.set_text("%s nipistä reunaa renkaiden kohdalta   %s lopeta" % [h, f])
			_huuda("nypyt", 0.7)
		"siirto":
			_silma_k = SILMA + Vector3(-0.3, 0.02, 0.0)
			_katse_k = KATSE + Vector3(-0.3, 0, 0.03)
			_siirto_a = TYO
			_siirto_b = PELTI + (PAIKAT[_nro] as Vector3) + Vector3(0, PELTI_Y, 0)
			_sano("siirto", 1.6)
			_keys.set_text("%s lopeta" % f)
			_huuda("pellille_vika" if _nro >= MAARA - 1 else "pellille", 0.6)
		"uuniin":
			_sano("uuniin", 3.0)
			_keys.set_text("%s lopeta" % f)
		"voitelu":
			_silma_k = SILMA_VOITELU
			_katse_k = PELTI + Vector3(0.03, 0.0, -0.02)
			_silma = _silma_k
			_katse = _katse_k
			_kasi.clear()  # leikkaus uunilta: kädet suoraan paikoilleen
			_suti_p = (_lepo[_suti].xf as Transform3D) * Vector3(0, SUTI_KARKI, 0)
			_suti_xf = _lepo[_suti]
			_sano("voitelu")
			_keys.set_text("%s pidä pohjassa ja sivele voisulaa   %s lopeta" % [h, f])
			_huuda("voi", 0.8)
		"valmis":
			_silma_k = PELTI + Vector3(0.03, 0.4, 0.26)
			_katse_k = PELTI + Vector3(0.0, 0.0, -0.015)
			_sano("valmis", 4.0)
			_keys.set_text("")
			_huutelu.ika = 99.0
			_huuda("valmis")
			Sfx.palaute("voitto")


func _process(delta: float) -> void:
	if _done:
		return
	_aika += delta
	_t += delta
	_say_t = maxf(0.0, _say_t - delta)
	_huutelu.askel(delta)
	_himmennys = move_toward(_himmennys, _himm_kohde, delta * 3.5)
	_fade.color.a = _himmennys
	if Lopetus.pyydetty():
		_valmis(false)
		return
	if autopilot:
		_botti(delta)
	else:
		Syote.nappaimet_hiirena(delta)  # kursori myös liikenäppäimillä ja painallus toimintonäppäimellä (V-1006)
	_silma = _silma.lerp(_silma_k, 1.0 - exp(-delta * 5.0))
	_katse = _katse.lerp(_katse_k, 1.0 - exp(-delta * 5.0))
	_cam.look_at_from_position(to_global(_silma + _nojaus), to_global(_katse + _nojaus * Vector3(1, 0, 1)), global_transform.basis * Vector3(0, 0.3, -1.0))
	var os := _tasolla(_raw, YL)
	_osoitin = os + Vector3(sin(_aika * 5.0), 0, cos(_aika * 4.3)) * drunk * 0.022
	match _phase:
		"alku":
			if _t > 1.9:
				_vaihe("kaulinta")
		"kaulinta":
			_kaulinta(delta)
		"tayte":
			_tayte(delta)
		"nypyt":
			_nypyt(delta)
		"siirto":
			_siirto(delta)
		"uuniin", "paisto", "uunista":
			_uuni(delta)
		"voitelu":
			_voitelu(delta)
		"valmis":
			if _t > 3.2:
				_valmis(true)
				return
	_klikit.clear()
	_kadet(delta)
	_hud_c.queue_redraw()


func _valmis(ok: bool) -> void:
	if _done:
		return
	_done = true
	if ok:
		var s := 0.0
		for v: float in _laadut:
			s += v
		laatu = s / maxf(1.0, float(_laadut.size()))
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(ok)
	queue_free()


# --- Kaulinta ------------------------------------------------------------------------------------------------------

## Pulikka paikkaan p: pyörii matkan mukaan (ei luista laudalla).
func _pulikka_paikkaan(p: Vector3) -> void:
	var dz := p.z - _pul_p.z
	_pul_p = p
	_pul_kierto += dz / PUL_R
	_pulikka.position = _pul_p
	_pulikka_m.basis = Basis(Vector3.RIGHT, _pul_kierto) * Basis(Vector3(0, 0, 1), PI / 2.0)


## Pulikka takaisin laudan takareunaan (kädet vielä sen päällä): true, kun se on perillä.
func _pulikka_lepoon(delta: float) -> bool:
	if _pulikka_levossa:
		return true
	_kammen_z = lerpf(_kammen_z, 0.0, 1.0 - exp(-delta * 6.0))
	_pulikka_paikkaan(_pul_p.lerp(PUL_LEPO, 1.0 - exp(-delta * 7.0)))
	if _pul_p.distance_to(PUL_LEPO) < 0.004:
		_pulikka_paikkaan(PUL_LEPO)
		_pulikka_levossa = true
	return _pulikka_levossa


func _kaulinta(delta: float) -> void:
	var d := _nyt
	_pallo_tyokohtaan(delta)
	var rm := _keskisade(d)
	var t := _paksuus(d)
	var kohde := PUL_LEPO
	if _pallo_lento < 0.0 and _pidossa == null and (_t > 0.45 or not _pulikka_levossa):
		_pulikka_levossa = false
		kohde = Vector3(clampf(_osoitin.x, TYO.x - 0.04, TYO.x + 0.04), 0.0, clampf(_osoitin.z, TYO.z - KAULINTA_Z, TYO.z + KAULINTA_Z))
		# Pulikka kulkee kuoren yli: paksun pallon kohdalla kumpu, ohuen kuoren päällä tasaisesti.
		var dzk := absf(kohde.z - TYO.z) / (rm + PUL_R * 0.7)
		var kumpu := sqrt(maxf(0.0, 1.0 - dzk * dzk)) if dzk < 1.0 else 0.0
		kohde.y = YL + PUL_R + t * (0.92 if _lmb else 1.0) * lerpf(kumpu, minf(1.0, kumpu * 3.0), clampf((rm - R0) / 0.02, 0.0, 1.0))
	var ed := _pul_p
	_pulikka_paikkaan(_pul_p.lerp(kohde, 1.0 - exp(-delta * 16.0)))
	var dz := _pul_p.z - ed.z
	_kammen_z = clampf(lerpf(_kammen_z, 0.0, 1.0 - exp(-delta * 3.0)) - dz * 0.35, -0.02, 0.022)
	var paalla := absf(_pul_p.z - TYO.z) < rm + 0.006
	# Vedon vaihtuessa kuorta käännetään (kaulitaan, käännetään, kaulitaan): kuori pysyy pyöreänä.
	if absf(dz) > 0.0002:
		var suunta := 1 if dz > 0.0 else -1
		if suunta != _veto:
			if _veto_matka > 0.035 and _lmb:
				_kulma_k += 0.7
			_veto = suunta
			_veto_matka = 0.0
		_veto_matka += absf(dz)
	if absf(_kulma_k - float(d.kulma)) > 0.002:
		d.kulma = lerpf(float(d.kulma), _kulma_k, 1.0 - exp(-delta * 12.0))
		(d.n as Node3D).rotation.y = -float(d.kulma)
	if _lmb and paalla and not _pulikka_levossa and absf(dz) > 0.00001:
		var sade: PackedFloat32Array = d.sade
		var kova := clampf(pow(R0 / rm, 0.3), 0.55, 1.0)
		for j in NA:
			sade[j] += KAULINTA_K * absf(dz) * pow(absf(sin(TAU * j / NA + float(d.kulma))), 1.5) * kova  # vedon suuntaan (maailman Z)
		var uusi := sade.duplicate()
		for j in NA:  # reuna pysyy pehmeänä
			uusi[j] = sade[j] * 0.6 + (sade[posmod(j - 1, NA)] + sade[(j + 1) % NA]) * 0.2
		d.sade = uusi
		_paivita(d, true, false)
		if randf() < absf(dz) * 12.0:
			_polly.position = _pul_p + Vector3(randf_range(-0.07, 0.07), -PUL_R, 0)
			_polly.restart()
		if randf() < absf(dz) * 9.0:
			Sfx.play("cloth", -15.0, randf_range(0.7, 0.9))
	rm = _keskisade(d)
	if rm >= R_OK.x and not _sopiva_sanottu:
		_sopiva_sanottu = true
		_sano("sopiva", 3.0)
		Sfx.nappi("valinta", -6.0)
	if rm >= R_OK.y - 0.002 and not _ohut_sanottu:
		_ohut_sanottu = true
		_huuda("ohut", 1.0, true)
	if rm > R_REPEAA:
		_repesi()
		return
	if rm >= R_OK.x and not _lmb:
		_irti_t += delta
		if _irti_t > 0.45:
			var mn := INF
			var mx := 0.0
			for r: float in (d.sade as PackedFloat32Array):
				mn = minf(mn, r)
				mx = maxf(mx, r)
			_osat.pyoreys = clampf(inverse_lerp(0.72, 0.93, mn / mx), 0.0, 1.0)
			_osat.paksuus = 1.0 if rm <= R_OK.y else 0.6
			d.rf = minf(mn, rm) - REUNA - 0.003
			Sfx.palaute("onnistuminen")
			_vaihe("tayte")
	else:
		_irti_t = 0.0


func _repesi() -> void:
	_osat.repeamat = int(_osat.repeamat) + 1
	_repeamat += 1
	var sade: PackedFloat32Array = _nyt.sade
	for j in NA:
		sade[j] = R0 * (0.97 + 0.06 * _kohina(j, _repeamat + 31))
	_nyt.sade = sade
	_paivita(_nyt, true, false)
	_sopiva_sanottu = false
	_ohut_sanottu = false
	_irti_t = 0.0
	_sano("repesi", 3.0)
	_huutelu.ika = 99.0
	_huuda("repesi", 1.0, true)
	Sfx.palaute("virhe")
	_polly.position = TYO + Vector3(0, 0.02, 0)
	_polly.restart()


# --- Täyte ---------------------------------------------------------------------------------------------------------

func _tayte(delta: float) -> void:
	var d := _nyt
	if not _pulikka_lepoon(delta) or _pidossa != _lusikka:
		return  # pulikka ensin syrjään ja lusikka kulhosta käteen (_kadet)
	var keski: Vector3 = (d.n as Node3D).position
	var t := _paksuus(d)
	var kos := _tasolla(_raw, KULHO_H)
	var kulhossa := Vector2(kos.x - KULHO.x, kos.z - KULHO.z).length() < KULHO_R * 1.05
	var kuorella := Vector2(_osoitin.x - keski.x, _osoitin.z - keski.z).length() < float(d.rf)
	# Lusikan pesä seuraa kursoria; kauhaisu käy kulhossa ja pudotus kallistaa pesän eteen.
	var karki := Vector3(clampf(_osoitin.x, -0.3, 0.56), YL + 0.05, clampf(_osoitin.z, -0.2, 0.19))
	var taakse := 0.9
	if kulhossa:
		karki = Vector3(kos.x, KULHO_H + 0.03, kos.z)
	var levittaa := _lmb and not _lusikassa and _lus_tila == "" and kuorella and _nokareita > 0
	if levittaa:
		karki.y = YL + t + maxf(_tavoite_h, 0.004) + 0.004
		taakse = 1.15
	match _lus_tila:
		"kauha":
			_lus_t += delta / 0.55
			var u := sin(clampf(_lus_t, 0.0, 1.0) * PI)
			karki = Vector3(KULHO.x - 0.02 + 0.035 * _lus_t, KULHO_H * 0.62 + 0.035 - u * 0.045, KULHO.z + 0.01)
			taakse = 0.9 - 0.35 * u
			if _lus_t >= 0.5 and not _lusikassa:
				_lusikassa = true
				Sfx.nappi("poiminta", -3.0)
			if _lus_t >= 1.0:
				_lus_tila = ""
		"pudotus":
			_lus_t += delta / 0.38
			karki = _lus_kohde + Vector3(0, 0.03, 0)
			taakse = 0.9 - 0.8 * sin(clampf(_lus_t, 0.0, 1.0) * PI)
			if _lus_t >= 0.55 and _lusikassa:
				_lusikassa = false
				_nokare_kuorelle(_lus_kohde)
			if _lus_t >= 1.0:
				_lus_tila = ""
	_lus_p = _lus_p.lerp(karki, 1.0 - exp(-delta * 18.0))
	_lus_taakse = lerpf(_lus_taakse, taakse, 1.0 - exp(-delta * 14.0))
	_lus_xf = _ratkaise_ote(_lus_p, LUSIKKA_KARKI, LUSIKKA_OTE, _lus_taakse, 0.3)
	_nokare.visible = _lusikassa
	for k: Vector2 in _klikit:
		if _lus_tila != "":
			break
		if kulhossa and not _lusikassa and _nokareita < NOKAREITA:
			_lus_tila = "kauha"
			_lus_t = 0.0
		elif _lusikassa and kuorella:
			_lus_tila = "pudotus"
			_lus_t = 0.0
			_lus_kohde = Vector3(_osoitin.x, YL + t, _osoitin.z)
		elif _lusikassa:
			_huuda("ohi", 1.0, true)
			Sfx.play("cloth", -10.0)
	if levittaa:
		_levita(d, Vector2(_osoitin.x - keski.x, _osoitin.z - keski.z), delta)
	if _nokareita >= NOKAREITA and _lus_tila == "" and not _lusikassa:
		_peitto = _peittavyys(d)
		if _peitto >= TASAINEN:
			_osat.tasaisuus = clampf(inverse_lerp(0.8, 0.97, _peitto), 0.0, 1.0)
			Sfx.palaute("onnistuminen")
			_vaihe("nypyt")


## Nokare kuorelle kohtaan p (pelin avaruus): kumpu korkeuskenttään (rönttösen omassa, kiertyneessä kehyksessä).
func _nokare_kuorelle(p: Vector3) -> void:
	var d := _nyt
	var q3: Vector3 = (d.n as Node3D).to_local(to_global(p))
	var q := Vector2(q3.x, q3.z)
	var h: PackedFloat32Array = d.h
	h[0] += NOKARE_H * exp(-q.length_squared() / (2.0 * NOKARE_S * NOKARE_S))
	for k in range(1, NR + 1):
		for s in NS:
			var dd := (_tayte_p(d, k, s) - q).length_squared()
			h[_tayte_i(k, s)] += NOKARE_H * exp(-dd / (2.0 * NOKARE_S * NOKARE_S))
	d.h = h
	_nokareita += 1
	if _nokareita >= NOKAREITA:
		# Tavoitekorkeus: sama tilavuus tasaisena koko täytealalle.
		var paino := 0.25
		for k in range(1, NR + 1):
			paino += float(k) * NS
		_tavoite_h = _tilavuus(d) / paino
		_sano("levita", 3.0)
		_huuda("levita", 0.7)
	_paivita(d, false, true)
	Sfx.play("roiske", -16.0, 0.8)


## Lusikan selkä tasoittaa täytettä kohdan q ympäriltä (rönttösen kehys): korkeudet kohti alueen keskiarvoa, tilavuus säilyy.
func _levita(d: Dictionary, q_peli: Vector2, delta: float) -> void:
	var q3: Vector3 = (d.n as Node3D).to_local(to_global(Vector3(q_peli.x, 0, q_peli.y) + (d.n as Node3D).position))
	var q := Vector2(q3.x, q3.z)
	var h: PackedFloat32Array = d.h
	var v0 := _tilavuus(d)
	var summa := 0.0
	var paino := 0.0
	var mukana: Array = []
	if q.length() < SIVELLIN:
		mukana.append([0, 0.25])
	for k in range(1, NR + 1):
		for s in NS:
			if (_tayte_p(d, k, s) - q).length() < SIVELLIN:
				mukana.append([_tayte_i(k, s), float(k)])
	for m: Array in mukana:
		summa += h[m[0]] * float(m[1])
		paino += float(m[1])
	if paino <= 0.0:
		return
	var ka := summa / paino
	var kk := 1.0 - exp(-delta * 10.0)
	for m: Array in mukana:
		h[m[0]] = lerpf(h[m[0]], ka, kk)
	d.h = h
	var v1 := _tilavuus(d)
	if v1 > 0.0:
		for i in h.size():
			h[i] *= v0 / v1
		d.h = h
	_paivita(d, false, true)
	if randf() < delta * 5.0:
		Sfx.play("cloth", -18.0, 1.3)


func _peittavyys(d: Dictionary) -> float:
	var h: PackedFloat32Array = d.h
	var raja := _tavoite_h * 0.5
	var ok := 0.25 if h[0] >= raja else 0.0
	var kaikki := 0.25
	for k in range(1, NR + 1):
		for s in NS:
			kaikki += float(k)
			if h[_tayte_i(k, s)] >= raja:
				ok += float(k)
	return ok / kaikki


# --- Rypytys -------------------------------------------------------------------------------------------------------

## Rypyn k nipistyskohta pelin avaruudessa: reunakaistan keskellä.
func _nypyn_paikka(k: int) -> Vector3:
	var d := _nyt
	var a := TAU * (float(k) * SPR + (SPR - 1) / 2.0) / NA
	var j := (k * SPR + SPR / 2) % NA
	var r: float = (d.sade as PackedFloat32Array)[j] - REUNA * 0.5
	return (d.n as Node3D).position + Basis(Vector3.UP, -float(d.kulma)) * Vector3(cos(a) * r, _paksuus(d), sin(a) * r)


func _nypyt(delta: float) -> void:
	var d := _nyt
	_nyppy_t += delta
	var t := _paksuus(d)
	var pk: PackedFloat32Array = d.p_k
	var p: PackedFloat32Array = d.p
	for k: Vector2 in _klikit:
		if _pidossa != null:
			break  # lusikka ensin takaisin kulhoon
		var paras := -1
		var bd := NYPPY_OSUMA
		for i in NYPYT:
			if pk[i] > 0.0:
				continue
			var dd := Vector2(_osoitin.x - _nypyn_paikka(i).x, _osoitin.z - _nypyn_paikka(i).z).length()
			if dd < bd:
				bd = dd
				paras = i
		if paras < 0:
			Sfx.play("cloth", -14.0, 1.2)
			continue
		var tarkkuus := 1.0 - bd / NYPPY_OSUMA
		pk[paras] = 0.72 + 0.28 * tarkkuus
		(_osat.rypyt as Array).append(tarkkuus)
		_nyppy_i = paras
		_nyppy_t = 0.0
		Sfx.play("cloth", -8.0)
		if tarkkuus < 0.35:
			_huuda("vino", 0.5, true)
	d.p_k = pk
	var muuttui := false
	for i in NYPYT:
		if p[i] < pk[i]:
			p[i] = minf(pk[i], p[i] + delta * 6.5)
			muuttui = true
	if muuttui:
		d.p = p
		_paivita(d, true, false)
	# Sormenpäät: nipistyksen ajan rypyn kohdalla reunassa, muuten kursorin luona reunan yläpuolella.
	var kohde := Vector3(clampf(_osoitin.x, TYO.x - 0.2, TYO.x + 0.2), YL + t + 0.03, clampf(_osoitin.z, TYO.z - 0.17, TYO.z + 0.2))
	if _nyppy_t < 0.3 and _nyppy_i >= 0:
		kohde = _nypyn_paikka(_nyppy_i) + Vector3(0, 0.014 + 0.012 * minf(1.0, _nyppy_t / 0.2), 0)
	_kasi_r = _kasi_r.lerp(kohde, 1.0 - exp(-delta * 18.0))
	if _rypytetty() >= NYPYT and not muuttui and _nyppy_t > 0.45:
		Sfx.palaute("onnistuminen")
		_vaihe("siirto")


# --- Siirto pellille -----------------------------------------------------------------------------------------------

func _siirto(_delta: float) -> void:
	var d := _nyt
	var u := clampf((_t - 0.4) / 0.65, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	if _t < 1.15:
		(d.n as Node3D).position = _siirto_a.lerp(_siirto_b, u) + Vector3(0, sin(u * PI) * 0.06, 0)
	elif not _valmiit.has(d):
		(d.n as Node3D).position = _siirto_b
		var osat: Array = _osat.rypyt
		var ryppy := 0.0
		for v: float in osat:
			ryppy += v
		ryppy = ryppy / maxf(1.0, float(osat.size()))
		_laadut.append(clampf((float(_osat.pyoreys) + float(_osat.paksuus) + float(_osat.tasaisuus) + ryppy) / 4.0
			- 0.12 * float(_osat.repeamat), 0.0, 1.0))
		_valmiit.append(d)
		(d.n as Node3D).reparent(_pelti, true)  # pellin mukana uuniin
		Sfx.play("cloth", -12.0)
	if _t >= 1.5:
		_nro += 1
		if _nro < MAARA:
			_pallo_lento = 0.0
			_kulma_k = 0.0
			_uusi_piiras()
			(_nyt.n as Node3D).visible = false
			_vaihe("kaulinta")
		else:
			_nyt = {}
			_himm_kohde = 1.0
			_vaihe("uuniin")


## Seuraava taikinapallo odottamasta työkohtaan (kaaressa), sitten se on kaulittava kuori.
func _pallo_tyokohtaan(delta: float) -> void:
	if _pallo_lento < 0.0:
		return
	_pallo_lento += delta / 0.5
	var i := _nro - 1
	if i < 0 or i >= _pallot.size():
		_pallo_lento = -1.0
		(_nyt.n as Node3D).visible = true
		return
	var pl: MeshInstance3D = _pallot[i]
	var u := clampf(_pallo_lento, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var a: Vector3 = (PALLOT[i] as Vector3) + Vector3(0, R0 * 0.62, 0)
	pl.position = a.lerp(TYO + Vector3(0, T0 * 0.6, 0), u) + Vector3(0, sin(u * PI) * 0.05, 0)
	if _pallo_lento >= 1.0:
		pl.visible = false
		(_nyt.n as Node3D).visible = true
		_pallo_lento = -1.0
		_polly.position = TYO + Vector3(0, 0.02, 0)
		_polly.restart()
		Sfx.play("cloth", -12.0, 0.7)


# --- Uuni ----------------------------------------------------------------------------------------------------------

func _uuni(delta: float) -> void:
	if uuni.is_empty():  # ei uunia (testilavastus): suoraan paistettuina voiteluun
		_paista()
		_himm_kohde = 0.0
		_vaihe("voitelu")
		return
	var luukku: Node3D = uuni.luukku
	var sisus := to_local(get_parent_node_3d().to_global(uuni.sisus as Vector3)) if get_parent_node_3d() != null else Vector3.ZERO
	var koko: Vector3 = uuni.koko
	var taso: float = (uuni.kannakkeet as Array)[1] - (uuni.sisus as Vector3).y
	match _phase:
		"uuniin":
			if _t < 0.35:
				return  # ruutu pimenee
			if _pelti.get_meta("uunissa", false) == false:
				# Leikkaus: pelti kannakkeille uuniin, luukku auki, silmä luukun edessä kyykyssä.
				_pelti.set_meta("uunissa", true)
				_pelti.position = sisus + Vector3(0, taso, 0.0)
				_pelti.rotation.y = PI / 2.0 if PELTI_KOKO.x > koko.x - 0.02 else 0.0
				_luukku = 1.25
				_silma_k = sisus + Vector3(-0.03, 0.62, 1.12)
				_katse_k = sisus + Vector3(0.0, 0.22, 0.2)
				_silma = _silma_k
				_katse = _katse_k
				_uunivalo = OmniLight3D.new()
				_uunivalo.position = sisus + Vector3(0, koko.y * 0.75, 0)
				_uunivalo.omni_range = 1.3
				_uunivalo.light_color = Color(1.0, 0.55, 0.2)
				_uunivalo.light_energy = 1.6
				add_child(_uunivalo)
				_valo.visible = false
				_himm_kohde = 0.0
				_kasi_kahvalla = 0.0
				_noja = 0.12  # selkä suorana: käsi yltää kahvaan olkapään liikeradalla myös luukun ollessa ylhäällä
				_kasi.clear()  # leikkaus: kädet suoraan paikoilleen
				_huuda("uuni", 0.8)
			# Käsi nostaa luukkua kahvasta puoliväliin ja päästää irti: luukku heilahtaa itse kiinni.
			if _luukku > LUUKKU_IRTI or _t < 1.5:
				_kasi_kahvalla = clampf((_t - 0.9) / 0.5, 0.0, 1.0)
			else:
				_kasi_kahvalla = maxf(0.0, _kasi_kahvalla - delta * 3.5)
			if _t > 1.5:
				_luukku = maxf(0.0, _luukku - delta * (1.5 if _luukku > LUUKKU_IRTI else 3.2))
			luukku.rotation.x = _luukku
			if _luukku <= 0.0 and _t > 1.6:
				if _luukku_ed > 0.0:
					Sfx.play("door_close", -8.0, 1.5)
				if _t > 2.9:
					_himm_kohde = 1.0
					_vaihe("paisto")
					_sano("paisto", 3.0)
			_luukku_ed = _luukku
		"paisto":
			if _t > 0.4 and _t - delta <= 0.4:
				Sfx.play("puuhella", -14.0, 1.0)
				_paista()
			if _t > 1.6:
				# Kuva on pimeänä: käsi valmiiksi kahvalle ja luukku raolleen, niin avaus alkaa kesken liikkeen.
				_luukku = LUUKKU_RAKO
				luukku.rotation.x = _luukku
				_kasi_kahvalla = 1.0
				_kasi.clear()
				_himm_kohde = 0.0
				_vaihe("uunista")
				_sano("uunista", 3.0)
				Sfx.play("bell", -8.0, 1.6)
		"uunista":
			_kasi_kahvalla = 1.0 if _luukku < 1.3 else maxf(0.0, _kasi_kahvalla - delta * 2.5)
			if _t > 0.45:
				_luukku = minf(1.35, _luukku + delta * 1.1)
			luukku.rotation.x = _luukku
			if _luukku > 0.4 and not _hoyry.emitting:
				_hoyry.position = sisus + Vector3(0, koko.y * 0.8, koko.z * 0.5)
				_hoyry.emitting = true
			if _t > 2.9:
				_himm_kohde = 1.0
			if _t > 3.3:
				# Leikkaus takaisin tasolle: pelti paikalleen, luukku kiinni.
				luukku.rotation.x = _luukku_alku
				_luukku = 0.0
				_noja = NOJA
				_kasi.clear()
				_pelti.position = PELTI
				_pelti.rotation.y = 0.0
				if is_instance_valid(_uunivalo):
					_uunivalo.queue_free()
				_valo.visible = true
				_hoyry.position = PELTI + Vector3(0, 0.05, 0)
				_himm_kohde = 0.0
				_vaihe("voitelu")


var _luukku_ed := 0.0
## Alaotteessa kyynärpää on olkapään ja ranteen linjalla kyljen edessä. Vara on kapea (mitattu, tools/testit/ronttonen
## --osa=uuni): x +0,04 = kyynärvarren kierto 2..8° yli liikeradan, x -0,08 = olkavarren kierto 12° yli ja käsi ohi kahvasta.
const KYYNAR_UUNI := Vector3(-0.02, -0.3, 0.15)
const KAHVA_X := 0.14  # otekohta kahvan tangolla keskeltä oikealle (m)
const LUUKKU_IRTI := 0.55  # luukun kulma (rad), jossa käsi päästää irti suljettaessa
const LUUKKU_RAKO := 0.4  # luukun kulma, josta avaus alkaa (käsi jo kahvalla)


func _paista() -> void:
	for d: Dictionary in _valmiit:
		d.paisto = 1.0
		_paivita(d)
	_hoyry.emitting = true
	_hoyry.position = PELTI + Vector3(0, 0.05, 0)


# --- Voitelu -------------------------------------------------------------------------------------------------------

func _voitelu(delta: float) -> void:
	if _pidossa != _suti:
		return  # suti ensin voikasarista käteen (_kadet)
	var karki := Vector3(clampf(_osoitin.x, PELTI.x - 0.25, PELTI.x + 0.4), PELTI_Y + 0.07, clampf(_osoitin.z, -0.2, 0.19))
	var osuu := -1
	for i in _valmiit.size():
		var d: Dictionary = _valmiit[i]
		var c := _pp(d)
		if Vector2(_osoitin.x - c.x, _osoitin.z - c.z).length() < _keskisade(d) - REUNA * 0.3:
			osuu = i
	var sivelee := _lmb and osuu >= 0
	if sivelee:
		var d: Dictionary = _valmiit[osuu]
		karki.y = PELTI_Y + 0.021 + 0.003 * sin(_aika * 18.0)  # harjakset rypyn harjoilla
		if float(d.voi) < 1.0:
			d.voi = minf(1.0, float(d.voi) + delta / VOI_AIKA)
			_paivita(d, false, false)
			if randf() < delta * 4.0:
				Sfx.play("cloth", -18.0, 1.5)
	_suti_p = _suti_p.lerp(karki, 1.0 - exp(-delta * 18.0))
	_suti_xf = _ratkaise_ote(_suti_p, SUTI_KARKI, SUTI_OTE, 0.58 + (0.15 * sin(_aika * 18.0) if sivelee else 0.0), 0.25)
	if _voi_osuus() >= 0.999:
		for d: Dictionary in _valmiit:
			d.voi = 1.0
		_vaihe("valmis")


var _suti_p := Vector3.ZERO
var _lus_taakse := 0.92
var _veto := 0
var _veto_matka := 0.0
var _kulma_k := 0.0


# --- Botti (testit ja video) ---------------------------------------------------------------------------------------

var _botti_t := 0.0
var _botti_i := 0


func _botti_klikkaa(p: Vector3) -> void:
	_raw = _ruudulla(p)
	_klikit.append(_raw)


func _botti(delta: float) -> void:
	_botti_t += delta
	match _phase:
		"kaulinta":
			if _pallo_lento >= 0.0 or _t < 0.5:
				_lmb = false
				return
			var rm := _keskisade(_nyt)
			# Huolimaton botti kaulii sivusta (soikea kuori) ja liian pitkään (liian ohut), muttei repeämään asti.
			_lmb = rm < lerpf(R_OK.x, R_OK.y, 0.45 + 0.7 * autopilot_virhe) and _t > 0.9
			_raw = _ruudulla(TYO + Vector3(0.03 * autopilot_virhe, 0, sin(_t * 6.0) * minf(KAULINTA_Z, rm + 0.035)))
		"tayte":
			if _pidossa != _lusikka:
				_lmb = false
				_botti_t = 0.0
				return
			var keski: Vector3 = (_nyt.n as Node3D).position
			if _lus_tila != "" or _botti_t < 0.5:
				return
			if _nokareita < NOKAREITA:
				if not _lusikassa:
					_botti_klikkaa(KULHO + Vector3(0, KULHO_H, 0))
				else:
					var a := TAU * float(_nokareita) / NOKAREITA + 0.5
					_botti_klikkaa(keski + Vector3(cos(a), 0, sin(a)) * float(_nyt.rf) * 0.45)
				_botti_t = 0.0
			else:
				_lmb = true
				var kierros := _t * (2.6 - 1.2 * autopilot_virhe)
				var r := float(_nyt.rf) * (0.2 + 0.72 * fposmod(kierros * 0.23, 1.0))
				_raw = _ruudulla(keski + Vector3(cos(kierros * 2.4), 0, sin(kierros * 2.4)) * r)
		"nypyt":
			_lmb = false
			if _pidossa != null or _botti_t < 0.26 or _t < 0.9:
				return
			for i in NYPYT:
				if float((_nyt.p_k as PackedFloat32Array)[i]) <= 0.0:
					var harha := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * NYPPY_OSUMA * 0.8 * autopilot_virhe
					_botti_klikkaa(_nypyn_paikka(i) + harha)
					_botti_t = 0.0
					return
		"voitelu":
			_lmb = false
			if _pidossa != _suti or _t < 0.7:
				return
			for d: Dictionary in _valmiit:
				if float(d.voi) < 1.0:
					var c := _pp(d)
					_lmb = true
					_raw = _ruudulla(c + Vector3(cos(_t * 9.0), 0, sin(_t * 9.0)) * 0.025 + Vector3(0, PELTI_Y, 0))
					return
		_:
			_lmb = false
