extends "res://scripts/kasipeli.gd"
## Karhun kuvaus Kuhmon karhukätköstä omin silmin (retki_kuhmo.gd, #250 P12). Peli on kätkön lapsi: pelaaja istuu penkillä oppaan vieressä,
## edessä lainakamera (jarkkari.gd) hernepussin päällä ja aukon takana iltaniitty, jolle tulee nuori karhu, vanha uros ja emo pentuineen
## (karhukatkon_karhut.gd). Hyppy-näppäin pohjassa silmä etsimeen: hiiri tähtää, sivunäppäimet zoomaavat (70–210 mm) ja eteen/taakse tai
## rulla tarkentaa kiilamitan avulla. E laukaisee ja seuraava E kelaa filmin; molemmat kuuluvat niitylle, tuuli peittää äänen. Soittokello-
## näppäin naksauttaa kieltä: karhu nostaa pään tai nousee pystyyn, liika ajaa sen metsään. Valo hiipuu, ja suljinaika pitenee.
## Rulla on 12 ruutua. Lopuksi kuvat ovat paperilla kameralaudalla. Kuva pisteytetään rajauksesta, koosta, terävyydestä ja asennosta
## (0–100), paras jää voimaan (paras, kuvia). valo = {"env", "sky", "sun"}: iltavalo() asettaa ne (main.gd valo_ohitus).

const Jarkkari := preload("res://scripts/jarkkari.gd")
const Pose := preload("res://scripts/pose.gd")
const Karhut := preload("res://scripts/karhukatkon_karhut.gd")
const Etsin := preload("res://shaders/etsin.gdshader")
const Valokuva := preload("res://shaders/valokuva.gdshader")

const FILMI := 12
const SILMA := Vector3(0.30, 1.24, -2.66)
const FOV_LEPO := 62.0
const VIISTO := Vector2(0.85, 1.08)  # kameran kääntö oikealle ja vasemmalle ennen aukon pieltä (rad)
const MUSTA := 0.6
const NOSTO_AIKA := 0.45
const KEHYS := 0.80  # kuva-alan korkeus ruudun korkeudesta
const POLTTO := Vector2(70.0, 210.0)
const AUKKO := 5.6
const DIOPTRI := Vector2(1.0 / 70.0, 1.0 / 4.0)  # tarkennusalue 1/m
const KUVAN_KOKO := Vector2i(720, 480)
const SULJIN_AANI := 0.17
const KELAUS_AANI := 0.12
const NAKSAUS := 0.36
const KELAUS := 0.55  # s

const PUHE := {
	"alku": [["isäntä", "Kuiskaamalla sitten. Kamera on pussin päällä, siinä se ei tärise."], ["isäntä", "Istu hiljaa. Kun korpit lähtevät syötiltä, karhu on perillä."]],
	"korpit": [["isäntä", "Korpit väistivät. Se menee syötille."]],
	"nuori": [["isäntä", "Reunassa liikkuu. Nuori karhu, arka kuin mikä."]],
	"uros": [["isäntä", "Voi veljet. Se vanha uros. Kolmesataa kiloa, jos ei valehdella."]],
	"emo": [["isäntä", "Emo ja kaksi pentua! Pennut nousevat aina katsomaan."]],
	"katsoo": [["isäntä", "Se kuuli. Älä hengitä. Kuvaa."], ["isäntä", "Katsoo suoraan meihin. Nyt kuva."]],
	"pystyssa": [["isäntä", "Pystyssä! Nyt!"], ["isäntä", "Nousi ylös. Tuota kuvaa täällä istutaan."]],
	"pako": [["isäntä", "Siinä meni. Liikaa ääntä."], ["isäntä", "Ja niitty on taas tyhjä. Hiljempaa ensi kerralla."]],
	"tuuli": [["isäntä", "Nyt tuulee. Kelaa nyt, ei se kuule."], ["isäntä", "Tuuli peittää. Nyt saa räpsiä."]],
	"epatarkka": [["isäntä", "Tarkennus heitti. Keskellä kuva on poikki, kierrä se ehjäksi."]],
	"tarahti": [["isäntä", "Se tärähti. Pidä paikallaan, kun painat."]],
	"tyhja": [["isäntä", "Tuli nurmikosta kuva. Sekin on Kuhmoa."]],
	"pieni": [["isäntä", "Pistettä kuvasit. Vedä zoomi pitkäksi."]],
	"hyva": [["isäntä", "Tuo saattoi osua."], ["isäntä", "Hyvältä kuulosti."]],
	"hamara": [["isäntä", "Valo loppuu. Suljin on kohta niin hidas, että karhunkin pitää seistä."]],
	"naksaus": [["isäntä", "Varovasti sen kielen kanssa."]],
	"filmi": [["isäntä", "Filmi loppui. Katsellaan loput omilla silmillä."]],
	"pimea": [["isäntä", "Nyt ei näe enää kukaan mitään. Paitsi karhu."]],
}

var retki: Node3D
var valo := {}
var illan_siemen := 0  # testi: sama ilta joka kerta
var karhut: RefCounted
var kuvat: Array[Dictionary] = []  # otetut: {"tex", "pisteet", "syyt", ...}
var paras := 0
var kuvia := 0
var testi_zoom := -1
var testi_ohjaus := Vector2.ZERO  # testi: (zoomi, tarkennus) -1..1

var _vaihe := "kuvaus"  # kuvaus, kehitys (musta), kuvat
var _vaihe_t := 0.0
var _zoom := 0.0
var _poltto := 100.0
var _dioptri := 1.0 / 12.0
var _viritetty := true
var _kela := 0.0  # 1 -> 0 kelauksen aikana
var _peili := 0.0
var _painallus := 0.0
var _kam_kulma := Vector2(PI, 0.0)
var _kulmat: Array = []  # [aika, yaw, pitch]: tärähdys laukaisuhetkellä
var _kohde_d := 12.0
var _etsin: ColorRect
var _em: ShaderMaterial
var _attr: CameraAttributesPractical
var _vp: SubViewport
var _vpcam: Camera3D
var _runko_ote := {}
var _putki_ote := {}
var _sanottu := {}
var _alkuarvot := {}
var _hohde: DirectionalLight3D
var _tayte: DirectionalLight3D
var _laudalla: Array[Node3D] = []
var _peite := 0.0
var _opas_yaw := 0.0
var _kuvaus_odottaa := false
var _opas_istuu := false


func _start() -> void:
	retki.kuvaus(true)
	isanta = {"nimi": "Opas", "solmu": retki._guide}
	tuuli = true
	mouse_aims = false
	huojunta = 0.22
	_rajaus = "penkki"
	super()
	_leaves.visible = false  # kätkön sisällä ei lennä lehtiä
	_wind_label.visible = false  # tuuli kerrotaan tilannerivillä
	karhut = Karhut.new(retki, illan_siemen)
	karhut.katsepiste = retki.KAMERA
	karhut.tapahtui.connect(_tapahtui)
	_runko_ote = runko_ote(OIKEA_OTE[0], OIKEA_OTE[1], OIKEA_OTE[2])
	_putki_ote = _omat.ote("_l", Jarkkari.PUTKI_R, Vector3.ZERO, VASEN_OTE[0], VASEN_OTE[1], VASEN_OTE[2])
	yaw_center = PI
	_omat.kaanto = 0.0  # istuja kääntää päätä, ei vartaloa: kädet pysyvät laudalla olevassa kamerassa
	_yaw = PI + 0.62  # aluksi oppaaseen päin
	_pitch = -0.10
	_em = ShaderMaterial.new()
	_em.shader = Etsin
	_etsin = ColorRect.new()
	_etsin.material = _em
	_etsin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_etsin.visible = false
	_layer.add_child(_etsin)
	_layer.move_child(_etsin, 0)
	_attr = CameraAttributesPractical.new()
	_vp = SubViewport.new()
	_vp.size = KUVAN_KOKO
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_vpcam = Camera3D.new()
	_vpcam.near = 0.25
	_vp.add_child(_vpcam)
	_hohde = DirectionalLight3D.new()  # illan taivas metsän yllä: vastavalo turkin reunaan, ei varjoja
	_hohde.rotation_degrees = Vector3(-32, 205, 0)
	_hohde.shadow_enabled = false
	_hohde.light_specular = 0.6
	add_child(_hohde)
	_tayte = DirectionalLight3D.new()  # hämärän taivas kätkön yllä: karhun kylki ei jää mustaksi
	_tayte.rotation_degrees = Vector3(-48, 14, 0)
	_tayte.shadow_enabled = false
	_tayte.light_specular = 0.2
	add_child(_tayte)
	if valo.has("env"):
		var e: Environment = valo.env
		_alkuarvot = {"fog_height": e.fog_height, "fog_height_density": e.fog_height_density, "kulma": valo.sun.light_angular_distance}
		valo.sun.light_angular_distance = 2.5  # katon varjo ulottuu matalalla auringolla karhuihin: pehmeä reuna
	iltavalo()


# --- Iltavalo ------------------------------------------------------------------------------------------------------------------------

func ilta() -> float:
	return clampf(karhut.kello / Karhut.KESTO, 0.0, 1.0) if _vaihe == "kuvaus" else (0.0 if _vaihe == "kuvat" else 1.0)


## Matala aurinko kätkön takaa niitylle, punertuu ja sammuu; usva nousee lammesta. Kutsutaan joka ruutu kellon valon päälle.
func iltavalo() -> void:
	if not valo.has("env"):
		return
	var u := ilta()
	var e: Environment = valo.env
	var sky: ShaderMaterial = valo.sky
	var sun: DirectionalLight3D = valo.sun
	sun.rotation_degrees = Vector3(-lerpf(24.0, 9.0, u), -18.0 - 8.0 * u, 0)
	sun.light_color = Color(1.0, 0.84, 0.62).lerp(Color(1.0, 0.52, 0.27), smoothstep(0.0, 0.62, u)).lerp(Color(0.66, 0.60, 0.88), smoothstep(0.66, 0.92, u))
	sun.light_energy = lerpf(1.55, 0.34, smoothstep(0.40, 0.92, u))
	var top := Color(0.23, 0.38, 0.64).lerp(Color(0.10, 0.14, 0.30), u)
	var hor := Color(0.95, 0.80, 0.60).lerp(Color(0.96, 0.52, 0.34), smoothstep(0.0, 0.55, u)).lerp(Color(0.38, 0.33, 0.44), smoothstep(0.60, 1.0, u))
	sky.set_shader_parameter("top_color", top)
	sky.set_shader_parameter("horizon_color", hor)
	sky.set_shader_parameter("cloud_light", Color(1.0, 0.86, 0.70).lerp(Color(0.62, 0.36, 0.38), u))
	e.ambient_light_energy = lerpf(0.85, 0.80, u)
	e.fog_light_color = Color(0.80, 0.78, 0.72).lerp(Color(0.44, 0.46, 0.58), u)
	e.tonemap_exposure = lerpf(1.05, 1.60, u)
	e.fog_height = retki.global_position.y + 0.55
	e.fog_height_density = 0.26 * smoothstep(0.35, 0.95, u)
	_hohde.light_color = Color(0.86, 0.88, 1.0).lerp(Color(0.72, 0.62, 0.86), u)
	_hohde.light_energy = lerpf(0.50, 0.62, u)
	_tayte.light_color = Color(0.70, 0.72, 0.95)
	_tayte.light_energy = lerpf(0.25, 1.35, smoothstep(0.10, 0.70, u))


## Suljinaika (s) valon mukaan: 1/250 alussa, 1/15 hämärässä.
func suljinaika() -> float:
	return 1.0 / [250.0, 250.0, 125.0, 125.0, 60.0, 60.0, 30.0, 15.0][mini(int(ilta() * 8.0), 7)]


# --- Kasipelin koukut ----------------------------------------------------------------------------------------------------------------

## [kierto, kyynärpään vihje, vinous] (karhukatko_kuvat --osa=haerunko, haku)
const OIKEA_OTE := [20.5 * TAU / 24.0, Vector3(0.7, -0.5, -0.5), 0.2]
const VASEN_OTE := [3 * TAU / 24.0, Vector3(0.95, 0.1, 0.1), 0.3]


## Oikea käsi rungon päästä: sormet laajan sylinterin ympäri etupinnalle, peukalo tiukemmin taakse.
func runko_ote(kierto: float, kyynar: Vector3, vino: float, r := Jarkkari.RUNKO_R, peukalo := Jarkkari.PEUKALO_R) -> Dictionary:
	var o := _omat.ote("_r", r, Vector3.ZERO, kierto, kyynar, vino)
	var t := _omat.ote("_r", peukalo, Vector3.ZERO, kierto, kyynar, vino)
	o.rots = (o.rots as Dictionary).duplicate()
	for i: int in t.rots:
		if _omat.hahmo.skeleton.get_bone_name(i).begins_with("thumb"):
			o.rots[i] = t.rots[i]
	return o


func _rajaukset() -> Dictionary:
	return {"penkki": [SILMA, SILMA + Vector3(0, 0, -1)]}


func _huudot() -> Dictionary:
	return PUHE.merged(_lisarivit)


func _aanitaulu() -> Dictionary:
	return {
		"suljin": [[[190, 0.55, 60], [420, 0.30, 90], [1350, 0.18, 160]], 0.75, 85, 0.12],
		"peili": [[[230, 0.35, 70], [900, 0.16, 140]], 0.45, 110, 0.09],
		"kela": [[[1750, 0.22, 320], [2900, 0.12, 420]], 0.55, 380, 0.03],
		"vipu": [[[620, 0.30, 120], [1450, 0.18, 200]], 0.4, 160, 0.07],
		"rengas": [[], 0.16, 26, 0.12],
		"kieli": [[[1180, 0.65, 95], [1900, 0.25, 160]], 0.25, 260, 0.06],
		"kangas": [[], 0.30, 16, 0.24],
		"tyhja": [[[700, 0.25, 200]], 0.3, 300, 0.04],
		"paperi": [[], 0.45, 30, 0.14],
	}


func _ohjeteksti() -> String:
	match _vaihe:
		"kuvat":
			return "%s jatka" % Settings.cap("interact")
		"kehitys":
			return ""
	if _zoom > 0.5:
		return "%s %s   %s zoomi   [Rulla] tai %s tarkennus   %s naksauta kieltä" % [Settings.cap("interact"), "laukaise" if _viritetty else "kelaa filmi", Settings.pair("left", "right"), Settings.pair("forward", "back"), Settings.cap("bell")]
	if not _viritetty and kuvia < FILMI:
		return "%s kelaa filmi   %s pidä pohjassa: etsin   %s lopeta" % [Settings.cap("interact"), Settings.cap("jump"), Lopetus.cap()]
	return "%s pidä pohjassa: etsin   %s naksauta kieltä   %s lopeta" % [Settings.cap("jump"), Settings.cap("bell"), Lopetus.cap()]


func _tilanne() -> String:
	if _vaihe != "kuvaus":
		return ""
	return "Filmiä %d / %d%s" % [FILMI - kuvia, FILMI, "   Tuulee: ääni ei kanna" if _gust_env() > 0.45 else ""]


func _hud_esteet(s: Vector2) -> Array:
	if _zoom > 0.5:  # karhut ovat kuvassa: kupla reunaan
		return [Rect2(s.x * 0.25, s.y * 0.2, s.x * 0.5, s.y * 0.6)]
	if _vaihe == "kuvat":
		return [Rect2(s.x * 0.16, s.y * 0.30, s.x * 0.68, s.y * 0.5)]
	return [Rect2(s.x * 0.28, s.y * 0.30, s.x * 0.44, s.y * 0.35)]


# --- Tähtäys, tarkennus ja kamera -----------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == Settings.hiiren("jump"):
			return  # oikea nappi pohjassa: silmä etsimeen (_process)
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if _zoom > 0.5:
				_tarkenna(0.0035 * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0))
			return
	super(event)


func _tarkenna(d: float) -> void:
	_dioptri = clampf(_dioptri + d, DIOPTRI.x, DIOPTRI.y)


func _mouse_moved(rel: Vector2) -> void:
	var k := lerpf(1.0, _cam.fov / FOV_LEPO, 0.92)
	if _zoom > 0.5:
		_yaw = clampf(_yaw - rel.x * k, PI - VIISTO.x, PI + VIISTO.y)
		_pitch = clampf(_pitch - rel.y * k, -0.30, 0.22)
	else:
		_yaw = clampf(_yaw - rel.x, PI - 1.35, PI + 1.75)
		_pitch = clampf(_pitch - rel.y, -0.72, 0.45)


func kuvakulma() -> float:
	return rad_to_deg(2.0 * atan(12.0 / _poltto))


## Epätarkkuuden halkaisija filmillä (mm), kun kohde on etäisyydellä d (m).
func epatarkkuus(d: float) -> float:
	return _poltto * _poltto / AUKKO * absf(_dioptri - 1.0 / maxf(d, 0.5)) / 1000.0


func _kameran_tf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI + _kam_kulma.x) * Basis(Vector3.RIGHT, _kam_kulma.y), retki.KAMERA)


func _update_camera(delta: float) -> void:
	if _vaihe == "kuvat":
		_kuvien_kamera(delta)
		return
	var ylos := _vaihe == "kuvaus" and _end_t < 0.0 and (testi_zoom == 1 if testi_zoom >= 0 else (Input.is_action_pressed("jump") or Settings.hiiri_alhaalla("jump")) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var ennen := _zoom
	_zoom = move_toward(_zoom, 1.0 if ylos else 0.0, delta / NOSTO_AIKA)
	if (ennen == 0.0 and _zoom > 0.0) or (ennen == 1.0 and _zoom < 1.0):
		_soi("kangas", -22.0, 1.0 if _zoom > ennen else 0.85)
	if _zoom > 0.0:
		_yaw = clampf(_yaw, PI - VIISTO.x, PI + VIISTO.y) if ylos else _yaw
		_pitch = clampf(_pitch, -0.30, 0.22) if ylos else _pitch
	var kam := smoothstep(0.25, MUSTA, _zoom)  # kamera kääntyy katseen mukaan vasta silmällä, laudalla se osoittaa niitylle
	_kam_kulma = Vector2(lerpf(PI, _yaw, kam), _pitch * kam)
	if _zoom >= MUSTA and _vaihe == "kuvaus":
		var o := testi_ohjaus if testi_zoom >= 0 else Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward"))
		if o.x != 0.0:
			_poltto = clampf(_poltto * exp(o.x * 0.95 * delta), POLTTO.x, POLTTO.y)
		if o.y != 0.0:
			_tarkenna(-o.y * 0.040 * delta)
	# Hengitys ja humala: hernepussin varassa pieni, silmän edessä kasvava kulma polttovälin mukaan samana filmillä
	var h := huojunta * lerpf(1.0, 0.16 + drunk * 0.5, smoothstep(MUSTA, 1.0, _zoom))
	var hy := (0.0085 * sin(_t * 1.1) + 0.005 * sin(_t * 2.7 + 1.3) + 0.0025 * sin(_t * 6.1)) * h
	var hp := (0.0065 * sin(_t * 1.6 + 0.4) + 0.004 * sin(_t * 0.7) + 0.002 * sin(_t * 5.3 + 2.0)) * h
	var z := smoothstep(0.0, MUSTA, _zoom)
	var kanta := Basis(Vector3.UP, PI + _yaw + hy) * Basis(Vector3.RIGHT, _pitch + hp)
	if _zoom < MUSTA:
		var silma := _kameran_tf() * (Jarkkari.ETSIN + Vector3(0, 0.004, 0.030))
		eye = SILMA.lerp(silma, z)
		_cam.transform = Transform3D(kanta, eye + Vector3(0.004 * sin(_t * 0.8), 0.004 * sin(_t * 1.6), 0) * (1.0 - z))
		_cam.fov = lerpf(FOV_LEPO, 46.0, z)
		_cam.near = 0.1
		_cam.attributes = null
	else:
		var linssi := _kameran_tf() * Vector3(0, -0.004, -Jarkkari.PITUUS)
		_cam.transform = Transform3D(kanta, linssi)
		_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(kuvakulma() / 2.0)) / KEHYS))
		_cam.near = 0.25
		_syvateravyys()
		_cam.attributes = _attr
	_kulmat.append([_t, _yaw + hy, _pitch + hp])
	while _kulmat.size() > 2 and _t - float(_kulmat[0][0]) > 0.12:
		_kulmat.pop_front()


## Syväterävyys objektiivin mitoista: sumu alkaa, kun sumurengas on 0,05 mm filmillä.
func _syvateravyys() -> void:
	var k := 1000.0 * AUKKO / (_poltto * _poltto)  # dioptriaa / mm
	var taka := _dioptri - 0.05 * k
	var taka2 := _dioptri - 0.36 * k
	_attr.dof_blur_far_enabled = taka > 0.004
	if taka > 0.004:
		_attr.dof_blur_far_distance = 1.0 / taka
		_attr.dof_blur_far_transition = maxf((1.0 / taka2 if taka2 > 0.004 else 250.0) - 1.0 / taka, 0.3)
	var etu := 1.0 / (_dioptri + 0.05 * k)
	var etu2 := 1.0 / (_dioptri + 0.36 * k)
	_attr.dof_blur_near_enabled = true
	_attr.dof_blur_near_distance = etu
	_attr.dof_blur_near_transition = maxf(etu - etu2, 0.2)
	_attr.dof_blur_amount = 0.16


## Mihin etsimen keskipiste osuu: karhu (pallot rungon ja pään kohdalla) tai maa.
func _keskipiste() -> float:
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	var paras_d := INF
	for k: Dictionary in karhut.karhut:
		var n: Node3D = k.solmu
		for luu: String in ["paa", "rinta", "selka", "juuri"]:
			var p: Vector3 = retki.to_local(n.paikka(luu)) - o
			var t := p.dot(d)
			var r: float = (0.16 if luu == "paa" else 0.36) * float(k.koko)
			if t > 0.5 and (p - d * t).length() < r and t < paras_d:
				paras_d = t
	if paras_d < INF:
		return paras_d
	if d.y < -0.01:
		return minf((0.05 - o.y) / d.y, 60.0)
	return 60.0


# --- Kädet ---------------------------------------------------------------------------------------------------------------------------

func _kadet_lisa(dict: Dictionary, _delta: float) -> void:
	if _vaihe != "kuvaus" or _zoom >= MUSTA:
		return
	kumarrus = lerpf(0.20, 0.75, smoothstep(0.0, MUSTA, _zoom))
	_omat.siirto.z = lerpf(-0.150, -0.130, smoothstep(0.0, 0.3, _zoom))  # levossa kädelle jää varaa hengityksen liikkeeseen (ulottuma on rajalla)
	_omat.kaanto = 0.7 * smoothstep(0.25, MUSTA, _zoom)  # sama käyrä kuin kameralla (_kam_kulma)
	var tf := _kameran_tf()
	dict["_r"] = [_runko_ote, tf * Jarkkari.RUNKO]
	dict["_l"] = [_putki_ote, tf * Jarkkari.PUTKI]


func _kadet_valmis() -> void:
	_omat.hahmo.visible = _vaihe == "kuvaus" and _zoom < 0.44  # loppumatkalla ruutu on jo lähes musta
	var kam: Node3D = retki.kamera
	kam.visible = _vaihe == "kuvaus" and _zoom < MUSTA
	kam.transform = _kameran_tf()
	Jarkkari.aseta(kam, inverse_lerp(POLTTO.x, POLTTO.y, _poltto), inverse_lerp(DIOPTRI.x, DIOPTRI.y, _dioptri), sin(clampf(_kela, 0.0, 1.0) * PI), _painallus)


# --- Peli ----------------------------------------------------------------------------------------------------------------------------

func _peli(delta: float) -> void:
	_vaihe_t += delta
	iltavalo()
	_peili = maxf(0.0, _peili - delta)
	_painallus = maxf(0.0, _painallus - delta * 4.0)
	match _vaihe:
		"kuvaus":
			_kuvaus(delta)
		"kehitys":
			_peite = move_toward(_peite, 1.0, delta / 0.6)
			if _peite >= 1.0 and _vaihe_t > 1.7 and not _kuvaus_odottaa:
				_levita_kuvat()
		"kuvat":
			_peite = move_toward(_peite, 0.0, delta / 0.8)
	if _t > 0.15 and not _opas_istuu:  # reisien pinta luetaan paistetusta verkosta vasta muutaman ruudun jälkeen
		_opas_istuu = true
		Pose.hands_on_thighs(retki._guide, retki)
	_opas(delta)
	_etsin_paivita()


func _kuvaus(delta: float) -> void:
	karhut.tuuli = _gust_env()
	karhut.askel(delta)
	if _kela > 0.0:
		var ennen := _kela
		_kela = maxf(0.0, _kela - delta / KELAUS)
		if int(ennen * 14.0) != int(_kela * 14.0) and _kela > 0.35:
			_soi("kela", -19.0, randf_range(0.94, 1.06))
		if _kela <= 0.0:
			_viritetty = true
			_soi("vipu", -17.0)
	if _t > 1.0:
		_kerran("alku")
	if _gust_env() > 0.6 and not karhut.karhut.is_empty():
		_kerran("tuuli")
	if ilta() > 0.62:
		_kerran("hamara")
	if kuvia >= FILMI and _peili <= 0.0 and _end_t < 0.0:
		_kerran("filmi")
		if _aika_kuvasta() > 3.0:
			_lopeta_kuvaus()
	elif karhut.kello >= Karhut.KESTO:
		_kerran("pimea")
		if karhut.kello >= Karhut.KESTO + 3.0:
			_lopeta_kuvaus()


var _kuva_t := -100.0


func _aika_kuvasta() -> float:
	return _t - _kuva_t


func _kerran(laji: String) -> void:
	if not _sanottu.has(laji):
		_sanottu[laji] = true
		_huuda(laji, 1.0, true, true)


func _tapahtui(laji: String, _k: Dictionary) -> void:
	match laji:
		"korpit":
			Sfx.play("korppi", -9.0)
			_kerran("korpit")
		"nuori", "uros", "emo":
			_kerran(laji)
		"katsoo", "pystyssa", "pako":
			if _k.nimi == "uros" and laji == "pystyssa":
				Sfx.play_on(_k.solmu, "karhu", -10.0, 0.86)
			_huuda(laji, 0.7 if _sanottu.has(laji) else 1.0, true, true)
			_sanottu[laji] = true


func _action() -> void:
	match _vaihe:
		"kuvat":
			if _vaihe_t > 1.2:
				_quit()
			return
		"kehitys":
			return
	if _end_t >= 0.0 or _kela > 0.0:
		return
	if not _viritetty:
		if kuvia < FILMI:
			_kela = 1.0
			karhut.aani(KELAUS_AANI)
		else:
			_soi("tyhja", -16.0)
		return
	if _zoom < 0.95:
		_sano("Silmä etsimeen: pidä %s pohjassa." % _nappi("jump"), 2.2)
		return
	_laukaise()


func _hiiren_napit() -> Dictionary:
	return {"interact": "Hiiri vasen", "jump": "Hiiri oikea"}  # oikea nappi nostaa etsimen, ei tee Q:n asiaa


func _alt_action() -> void:
	if _vaihe != "kuvaus" or _end_t >= 0.0 or not Input.is_action_just_pressed("bell"):
		return
	naksauta()


func naksauta() -> void:
	if _huutelu.ika < 0.3:
		return
	_soi("kieli", -9.0, randf_range(0.94, 1.08))
	karhut.aani(NAKSAUS)
	if _t > 20.0 and karhut.karhut.is_empty():
		_kerran("naksaus")


func _can_quit() -> bool:
	if _vaihe == "kuvaus" and kuvia > 0:
		_lopeta_kuvaus()
		return false
	return _vaihe != "kehitys"


# --- Kuva -----------------------------------------------------------------------------------------------------------------------------

func _laukaise() -> void:
	_viritetty = false
	_kuva_t = _t
	kuvia += 1
	_painallus = 1.0
	var aika := suljinaika()
	_soi("suljin", -8.0, randf_range(0.97, 1.03))
	get_tree().create_timer(maxf(aika, 0.03) + 0.03, false).timeout.connect(func() -> void:
		if not _done:
			_soi("peili", -13.0))
	_peili = maxf(aika, 0.05) + 0.07
	# Tärähdys: kameran kulmanopeus viime hetkinä kertaa valotusaika, osuutena kuvan korkeudesta
	var a: Array = _kulmat[0]
	var b: Array = _kulmat[-1]
	var dt := maxf(float(b[0]) - float(a[0]), 0.016)
	var w := Vector2(float(b[1]) - float(a[1]), float(b[2]) - float(a[2])) / dt
	var tarahdys := w * aika / deg_to_rad(kuvakulma())
	var k := arvostele(tarahdys.length())
	k.tarahdys = Vector2(tarahdys.x / 1.5, tarahdys.y)
	k.ilta = ilta()
	k.numero = kuvia
	kuvat.append(k)
	paras = maxi(paras, int(k.pisteet))
	karhut.aani(SULJIN_AANI)
	_kommentti(k)
	_vpcam.global_transform = _cam.global_transform
	_vpcam.fov = kuvakulma()
	_vpcam.attributes = _attr.duplicate()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_kuvaus_odottaa = true
	await RenderingServer.frame_post_draw
	if _done or not is_instance_valid(_vp):
		return
	var im := _vp.get_texture().get_image()
	if im != null and not im.is_empty():
		im.generate_mipmaps()
		k.tex = ImageTexture.create_from_image(im)
	_kuvaus_odottaa = false


## Pisteet 0..100: rajaus 25, koko 25, terävyys 25, asento 25; syyt loppukommenttiin.
func arvostele(tarahdys: float) -> Dictionary:
	var tulos := {"pisteet": 0, "karhu": "", "rajaus": 0.0, "koko": 0.0, "terava": 0.0, "asento": 0.0, "tila": "", "tarkennus_mm": 0.0, "liike": tarahdys, "paa": false, "sumu_mm": 0.0}
	var inv := _cam.transform.affine_inverse()
	var kt := tan(deg_to_rad(kuvakulma() / 2.0))
	for k: Dictionary in karhut.karhut:
		var n: Node3D = k.solmu
		var r := Rect2()
		var eka := true
		var paa_sisalla := false
		var takana := false
		for luu: String in ["paa", "korva_o", "korva_v", "rinta", "selka", "juuri", "ranne_o", "ranne_v", "nilkka_o", "nilkka_v"]:
			var p: Vector3 = inv * retki.to_local(n.paikka(luu))
			if p.z > -0.5:
				takana = true
				break
			var q := Vector2(p.x / -p.z / (kt * 1.5), p.y / -p.z / kt)  # -1..1 kuva-alalla
			r = Rect2(q, Vector2.ZERO) if eka else r.expand(q)
			eka = false
			if luu == "paa":
				paa_sisalla = absf(q.x) < 0.94 and absf(q.y) < 0.94
		if takana:
			continue
		var d := (retki.to_local(n.paikka("paa")) - _cam.transform.origin).length()
		r = r.grow_individual(0.10 * float(k.koko) / d / kt / 1.5, 0.08 * float(k.koko) / d / kt, 0.10 * float(k.koko) / d / kt / 1.5, 0.04 * float(k.koko) / d / kt)
		var kuva := Rect2(-1, -1, 2, 2)
		var osa := r.intersection(kuva).get_area() / maxf(r.get_area(), 0.0001)
		if osa < 0.25:
			continue
		var keski := r.get_center()
		var rajaus := (1.0 - smoothstep(0.18, 0.85, Vector2(keski.x, keski.y * 0.8).length())) * smoothstep(0.45, 0.97, osa)
		var h := maxf(r.size.y / 2.0, r.size.x / 2.0 * 0.85)
		var koko := smoothstep(0.10, 0.52, h) * (1.0 - 0.5 * smoothstep(0.95, 1.5, h))
		var mm := epatarkkuus(d)
		var terava := (1.0 - smoothstep(0.055, 0.24, mm)) * (1.0 - smoothstep(0.006, 0.040, tarahdys))
		var kohti: float = n.paan_suunta().dot((_cam.global_position - n.paikka("paa")).normalized())
		var asento := 0.20 + 0.40 * smoothstep(0.35, 0.92, kohti)
		if n.pysty > 0.6:
			asento += 0.40
		elif k.tila == "syo" and n.tila == "syo":
			asento += 0.10
		elif not (k.emo as Dictionary).is_empty():
			asento += 0.15
		elif n.tila == "haistele" or float(k.vauhti) > 0.3:
			asento += 0.15
		if not paa_sisalla:
			asento *= 0.2
			rajaus *= 0.4
		var summa := 25.0 * (rajaus + koko + minf(asento, 1.0)) * lerpf(0.35, 1.0, terava) + 25.0 * terava
		summa *= smoothstep(0.04, 0.22, h)  # piste taustalla ei ole karhukuva
		if summa > float(tulos.pisteet) or tulos.karhu == "":
			tulos.merge({"pisteet": roundi(summa), "karhu": k.nimi, "rajaus": rajaus, "koko": koko, "terava": terava, "asento": asento, "tila": "pystyssa" if n.pysty > 0.6 else str(k.tila), "tarkennus_mm": mm, "paa": paa_sisalla, "kohti": kohti, "sumu_mm": mm}, true)
	if tulos.karhu == "":
		tulos.sumu_mm = epatarkkuus(_kohde_d)
	return tulos


func _kommentti(k: Dictionary) -> void:
	if k.karhu == "":
		_huuda("tyhja", 0.8, false, true)
	elif float(k.koko) < 0.25:
		_huuda("pieni", 0.8, false, true)
	elif float(k.tarkennus_mm) > 0.15:
		_huuda("epatarkka", 0.9, false, true)
	elif float(k.liike) > 0.02:
		_huuda("tarahti", 0.9, false, true)
	elif int(k.pisteet) >= 60:
		_huuda("hyva", 0.7, false, true)


# --- Opas ----------------------------------------------------------------------------------------------------------------------------

## Oppaan pää: puhuessa pelaajaan, muuten lähimpään karhuun tai niitylle.
func _opas(delta: float) -> void:
	var o: Node3D = retki._guide
	var paa: Vector3 = o.transform * (o.bone_position("Head") as Vector3)
	var kohde := Vector3(-2, 0.8, -14)
	if _vaihe == "kuvat":
		kohde = Vector3(0.05, 0.9, -3.3) if not (_huutelu.nakyy() and _isanta_puhuu) else eye
	elif _huutelu.nakyy() and _isanta_puhuu:
		kohde = SILMA
	elif not karhut.karhut.is_empty():
		kohde = (karhut.karhut[0].solmu as Node3D).position + Vector3(0, 0.7, 0)
	var d := o.transform.basis.inverse() * (kohde - paa)
	_opas_yaw = lerpf(_opas_yaw, clampf(atan2(-d.x, -d.z), -1.1, 1.1), 1.0 - exp(-3.5 * delta))
	o.set_override("neck_01", Vector3.UP, _opas_yaw * 0.45)
	o.set_override("Head", Vector3.UP, _opas_yaw * 0.55)


# --- Valmiit kuvat --------------------------------------------------------------------------------------------------------------------

func _lopeta_kuvaus() -> void:
	if _vaihe != "kuvaus":
		return
	if kuvia == 0:
		_quit()
		return
	_vaihe = "kehitys"
	_vaihe_t = 0.0
	testi_zoom = 0 if testi_zoom >= 0 else -1
	_soi("kangas", -20.0, 0.8)


## Laudan paikat: paras keskellä isona, muut sen ympärillä. [x, z, kierto, leveys]
const PAIKAT := [[0.10, -3.300, 0.02, 0.252], [-0.165, -3.330, 0.13, 0.152], [0.355, -3.325, -0.10, 0.152], [-0.155, -3.200, -0.07, 0.152], [0.350, -3.195, 0.09, 0.152]]


func _levita_kuvat() -> void:
	_vaihe = "kuvat"
	_vaihe_t = 0.0
	_zoom = 0.0
	_cam.attributes = null
	_cam.near = 0.1
	karhut.tyhjenna()
	for n: Node3D in retki.laudan_tavarat:
		n.visible = false
		_laudalla.append(n)
	var l := kuvat.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.pisteet) > int(b.pisteet))
	for i in mini(l.size(), PAIKAT.size()):
		var k: Dictionary = l[i]
		var p: Array = PAIKAT[i]
		var q := PlaneMesh.new()
		q.size = Vector2(p[3], float(p[3]) / 1.5 * 1.02)
		var m := ShaderMaterial.new()
		m.shader = Valokuva
		m.set_shader_parameter("kuva", k.get("tex"))
		m.set_shader_parameter("tarahdys", (k.tarahdys as Vector2).limit_length(0.12))
		m.set_shader_parameter("siemen", float(k.numero) * 7.3)
		m.set_shader_parameter("hamara", k.ilta)
		m.set_shader_parameter("sumu", clampf(log(1.0 + float(k.sumu_mm) * 26.0) / log(2.0) - 1.4, 0.0, 4.0) if not _on_dof() else 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(p[0], 0.8862 + 0.0012 * (mini(l.size(), PAIKAT.size()) - i), p[1])
		mi.rotation.y = p[2]
		add_child(mi)
		k.solmu = mi
	iltavalo()
	var a := _aim_to_from(KUVASILMA, Vector3(0.10, 0.886, -3.285))
	_yaw = a.x
	_pitch = a.y
	_soi("paperi", -12.0)
	var paras_k: Dictionary = l[0]
	_sano("Filmi kehitettynä. Paras ruutu %d / 100" % paras, 6.0)
	get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
		if not _done:
			_puhu(_loppurivi(paras_k)))


const KUVASILMA := Vector3(0.10, 1.32, -2.985)


func _on_dof() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func _puhu(t: String) -> void:
	_lisarivit = {"rivi": [["isäntä", t]]}
	_huuda("rivi", 1.0, true, true)


var _lisarivit := {}


func _loppurivi(k: Dictionary) -> String:
	if k.karhu == "":
		return "Hyviä niittykuvia. Karhu olisi ollut lisä."
	if int(k.pisteet) >= 85:
		return "Tuo suurennetaan. Ja minä kerron kaikille, että istuin vieressä."
	if int(k.pisteet) >= 60:
		return "Tuo kelpaa seinälle." if k.tila != "pystyssa" else "Pystyssä ja terävä. Tuo kelpaa seinälle."
	if float(k.tarkennus_mm) > 0.15:
		return "Tarkka kuva heinästä. Karhu on se ruskea sumu."
	if float(k.liike) > 0.02:
		return "Karhu liikkui tai sitten sinä. Luulen, että sinä."
	if float(k.koko) < 0.4:
		return "Karhu on tuo piste. Ei, tuo toinen piste."
	if not bool(k.paa):
		return "Komea peräpää. Pää jäi Venäjän puolelle."
	return "Karhu siinä on, sitä ei voi kieltää. Kasvot kohti, niin kelpaa seinälle."


func _aim_to_from(o: Vector3, p: Vector3) -> Vector2:
	var ed := eye
	eye = o
	var a := _aim_to(p)
	eye = ed
	return a


func _kuvien_kamera(_delta: float) -> void:
	eye = KUVASILMA
	_cam.transform = Transform3D(Basis(Vector3.UP, PI + _yaw) * Basis(Vector3.RIGHT, _pitch), eye + Vector3(0.004 * sin(_t * 0.8), 0.004 * sin(_t * 1.6), 0))
	_cam.fov = 50.0


func _cleanup() -> void:
	karhut.tyhjenna()
	for n in _laudalla:
		n.visible = true
	if valo.has("env") and not _alkuarvot.is_empty():
		(valo.env as Environment).fog_height = _alkuarvot.fog_height
		(valo.env as Environment).fog_height_density = _alkuarvot.fog_height_density
		(valo.sun as DirectionalLight3D).light_angular_distance = _alkuarvot.kulma
	var kam: Node3D = retki.kamera
	kam.visible = true
	kam.transform = Transform3D(Basis(), retki.KAMERA)
	Jarkkari.aseta(kam, 0.3, 0.5)
	retki.kuvaus(false)


# --- Ruutu ----------------------------------------------------------------------------------------------------------------------------

func _etsin_paivita() -> void:
	_etsin.visible = _zoom > MUSTA and _vaihe != "kuvat"
	if not _etsin.visible:
		return
	_kohde_d = lerpf(_kohde_d, _keskipiste(), 0.5)
	var s := _etsin.size
	var h := s.y * KEHYS / 2.0
	_em.set_shader_parameter("koko", s)
	_em.set_shader_parameter("kehys", Vector2(h * 1.5, h))
	var merkki := signf(_dioptri - 1.0 / _kohde_d)
	_em.set_shader_parameter("siirto", merkki * minf(epatarkkuus(_kohde_d) * 62.0, 26.0) * s.y / 720.0)
	_em.set_shader_parameter("sumu", 0.0 if _on_dof() else epatarkkuus(_kohde_d) * 14.0)
	_em.set_shader_parameter("peili", 1.0 if _peili > 0.0 else 1.0 - smoothstep(MUSTA, 0.95, _zoom))


func _piirra_peli(ci: Control, s: Vector2, f: Font, _vaalea: Color, _esteet: Array) -> void:
	if _vaihe != "kuvat" and _zoom > 0.0 and _zoom <= MUSTA:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, smoothstep(MUSTA - 0.25, MUSTA - 0.04, _zoom)))
	if _zoom > 0.9 and _vaihe == "kuvaus":
		_piirra_etsin(ci, s, f)
	if _vaihe == "kuvat" and not kuvat.is_empty():
		for k: Dictionary in kuvat:
			if not k.has("solmu"):
				continue
			var n: MeshInstance3D = k.solmu
			var q: Vector2 = (n.mesh as PlaneMesh).size
			var p := _ruudulla(n.position + n.basis * Vector3(0, 0, q.y / 2.0))
			var t := "%d" % int(k.pisteet)
			var isolla: bool = int(k.pisteet) == paras and q.x > 0.2
			var fs := 26 if isolla else 18
			if isolla:
				t += " / 100"
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
			var r := Rect2(p.x - w / 2.0, p.y - fs * 0.75, w, fs * 1.45)
			MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 7, 2, Color(0.35, 0.25, 0.15), 1)
			ci.draw_string(f, r.position + Vector2(0, fs * 1.08), t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(0.20, 0.14, 0.08))
	if _peite > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _peite))


## Etsimen alareunan punaiset numerot: suljinaika ja aukko, polttoväli ja filmin tila.
func _piirra_etsin(ci: Control, s: Vector2, f: Font) -> void:
	var y := s.y / 2.0 + s.y * KEHYS / 2.0 - 12.0
	var x0 := s.x / 2.0 - s.y * KEHYS * 0.75
	var puna := Color(1.0, 0.22, 0.12)
	var hidas := suljinaika() > 1.0 / 60.0
	if not hidas or fposmod(_t, 0.6) < 0.42:  # vilkkuu, kun käsivara ei enää riitä
		_led(ci, f, Vector2(s.x / 2.0 - 70.0, y), "%d" % roundi(1.0 / suljinaika()), puna)
	_led(ci, f, Vector2(s.x / 2.0 + 24.0, y), "5.6", puna)
	if not _viritetty:
		_led(ci, f, Vector2(s.x / 2.0 + 86.0, y), "KELAA" if kuvia < FILMI else "LOPPU", puna)
	_led(ci, f, Vector2(x0 + 14.0, y), "%d mm" % roundi(_poltto), Color(1, 1, 1, 0.55))
	var m := 1.0 / _dioptri
	_led(ci, f, Vector2(x0 + 104.0, y), ("%.0f m" % m) if m < 50.0 else "∞", Color(1, 1, 1, 0.55))


func _led(ci: Control, f: Font, p: Vector2, t: String, c: Color) -> void:
	ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(0, 0, 0, 0.75))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, c)


## Peliohjaimen poikkeukset (syote.gd): ristiohjain tarkentaa.
func ohjaimen_asettelu() -> Dictionary:
	return {"analogi": true, "ristikko": "rulla"}
