extends Node3D
## Räkäleima pelimaailmassa: Oulujärven lavan pihalla Marko istuu vihreän mopon selässä kädet tangolla (vaala.gd _build_yard_teens),
## ja hänen vasemman kätensä selässä on portsarin tuore leima. Rahaton pelaaja kostuttaa kämmenensä ja kopioi leiman omaan käteensä.
## Peli on teinien paikan (vaala.yard_root) lapsi, ja koordinaatit ovat sen kehyksessä: +Z = lavalle päin.
##   kopio: kämmen viedään leiman päälle (hiiri tai suuntanäppäimet) ja painetaan paikallaan. Muste kuivuu, kostea kämmen irrottaa
##          sitä paremmin, liian märkä levittää, liukuminen suttaa. Marko vilkaisee välillä: silloin käsi pois. Harhautus toimii
##          kahdesti.
##   peili: jälki on kämmenessä peilikuvana (ihokuva.gd: jälki lasketaan käsien todellisesta asennosta). Kämmen painetaan oman
##          vasemman käden selkään, jolloin kuva kääntyy oikein päin mutta haalistuu. Liian lyhyt painallus jää vaaleaksi, liian
##          pitkä suttaantuu. Kuvan voi myös jättää peilikuvaksi.
## finished({ok, q, mirrored, caught, dry, aborted}): q = kopion laatu 0–1.

signal finished(result: Dictionary)

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const MG := preload("res://scripts/mg_draw.gd")
const IhoKuva := preload("res://scripts/ihokuva.gd")
const KorkkiKuva := preload("res://scripts/korkki_kuva.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Riemu := preload("res://scripts/riemu.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const IHO := preload("res://shaders/leima_iho.gdshader")
## Peliohjaimen poikkeukset (syote.gd): vasen tatti on portaaton.
const OHJAIN := {"analogi": true}

const ALKU_T := 1.9
const DRY_T := 26.0  # tuoreen musteen kuivumisaika (s)
const LEIMA_D := 0.036  # leiman halkaisija (m)
const PALA_R := 0.038  # ihokuvan säde (m)
const MIN_Q := 0.12
const RIITTAA := 0.4  # tätä vähemmän mustetta kämmenessä: painallusta voi vielä jatkaa
const PEILI_S := 1.25  # toisen painalluksen mitta: palkki täynnä
const PEILI_HYVA := Vector2(0.56, 0.8)  # vihreä alue
const INK := Color(0.13, 0.07, 0.22)
const KERMA := Color(0.97, 0.94, 0.86)
const VIOLETTI := Color(0.47, 0.27, 0.72)
const HARHAT := ["Kato, järkkäri tulee!", "Hei, eikö toi oo Neumann?"]

const HUUDOT := {
	"juttu": [["sami", "Montako tuo sun Krossi kulkee alamäkeen?"], ["sami", "Kaveri poras sylinterin. Nyt se ei lähe käyntiin."],
		["sami", "Tuliko sulla se uus kasetti mukaan?"], ["sami", "Mennäänkö Zabukille, ku tää loppuu?"], ["sami", "Kato, ketju roikkuu. Kiristä joskus."],
		["minna", "Marko, tanssitko sää tänään vai et?"], ["minna", "Kattokaa, joku kahlaa taas aidan päästä!"], ["minna", "Humppa loppu. Nyt tulee hitaita."],
		["minna", "Marko, onko sulla purkkaa?"]],
	"katsoo": [["marko", "Mitä sää tuijotat mun kättä?"], ["marko", "Joo, just leimattiin. Älä hinkkaa sitä."], ["marko", "Mää en pese tätä koko iltana."],
		["marko", "Mitäs äijä?"]],
	"epaily": [["marko", "Hei, onko sulla käsi märkä?"], ["marko", "Mitä sää oikein teet?"]],
	"kiinni": [["marko", "Hei! Näpit irti mun leimasta!"], ["marko", "Yäk! Sää räit mun kädelle!"]],
	"harha1": [["marko", "Missä? Ei mun kaljat näy, eihän?"], ["marko", "Häh, missä?"]],
	"harha3": [["marko", "Joo joo. Vanha temppu."]],
	"nuolu": [["minna", "Nuoliko se just kättään?"], ["sami", "Mikä sua vaivaa?"]],
	"peili": [["sami", "Se on väärinpäin. Portsari osaa lukea."], ["minna", "Paina se vielä toiseen käteen, hölmö!"]],
	"hyva": [["sami", "No jo on! Menee täydestä."], ["minna", "Tuo on parempi ku mun oma."]],
	"haalea": [["sami", "Melko haalea. Pidä käsi taskussa."], ["minna", "Tuota ei usko kukaan. Kokeile silti."]],
	"peilina": [["sami", "Ei se katso. Tai sitten katsoo."], ["minna", "Peilikuvana? No, onnea matkaan."]],
	"kuiva": [["marko", "Kuivuhan se. Hyvä, nyt se pysyy."]],
}

var drunk := 0.0
var day_stamp := "4172"  # päivän leimassa näkyvä nelinumeroinen koodi
var marko: Node3D  # leimattu teini mopon selässä, muut kaksi juttelevat hänelle (main.gd antaa vaala.yard_teens)
var sami: Node3D
var minna: Node3D
var testi_alas := -1  # testi: toimintonäppäin pohjassa (1), ylhäällä (0), -1 = oikea syöte
var testi_kohta := Vector2.INF  # testi: kämmenen kohta leiman tasossa (m); INF = hiiri

var _phase := "kopio"  # kopio, peili, loppu
var _t := 0.0
var _pt := 0.0  # aika vaiheen alusta
var _done := false
var _juuri: Node3D
var _cam: Camera3D
var _ui: CanvasLayer
var _root: Control
var _keys: Control
var _huutelu := Huutelu.new()
var _puhujat: Array = []
var _mina: Node3D
var _olka0 := Vector3.ZERO
var _olat := {}
var _kasivarsi := 0.5
var _raw := Vector2.ZERO
var _alas := false
var _oli_alas := false

var _leima: Dictionary = {}  # ihokuvat: Markon kämmenselkä, oma oikea kämmen ja oma vasen kämmenselkä
var _kammen: Dictionary = {}
var _selka: Dictionary = {}
var _mat := {}  # niiden materiaalit
var _s := Vector3.ZERO  # leiman keskikohta ja taso pelin kehyksessä
var _su := Vector3.RIGHT
var _sv := Vector3.FORWARD
var _sn := Vector3.UP
var _korkeudet := {}  # kämmenen pienin nosto (m) kohdittain: iho ihoa vasten, ei sisään

var _kulma_k := 1.3  # oman käden kulma (_vk)
var _koht := Vector2(-0.1, 0.05)  # kämmenen kohta leiman tasossa (m)
var _lift := 1.0
var _press_t := 0.0
var _kosketus := false
var _acc := 0.0  # kämmeneen tarttunut muste 0..1
var _osuma_i := 0.0  # osuman painotettu summa
var _eka := Vector2.INF  # ensimmäisen kosketuksen kohta
var _liuku := Vector2.ZERO  # pisin siirtymä siitä painalluksen aikana
var _marka_i := 0.0
var _moist := 0.0
var _nuolu := -1.0  # kostutuksen aika
var _nuollut := false
var _susp := 0.0
var _gaze := "away"
var _gaze_t := 3.0
var _harha_n := 0
var _harha := 0.0
var _katse := Vector3.ZERO  # Markon katseen kohde nyt
var _q := 0.0
var _mirror := true
var _peili := -1.0  # toisen painalluksen aika
var _peili_lahto := 0.0
var _k := 0.0  # oikean käden matka vasemman päälle 0..1
var _k_u := [Vector3.ZERO, Vector3.ZERO]  # leiman, kämmenen ja kämmenselän kuvakoordinaatit
var _kam_uv := [Vector3.ZERO, Vector3.ZERO]
var _end_res := {}
var _end_t := -1.0
var _viesti := ""
var _viesti_t := 0.0
var _silma := Vector3.ZERO
var _kohde := Vector3.ZERO
var _fov := 58.0
var _alkuun := ALKU_T  # alussa kamera on lähellä leimaa, ja muste alkaa kuivua vasta sen jälkeen
var _rajat := {}
var _marko0 := {}  # Markon asento ennen peliä
var _suunta := 0.0  # vartalon suunta (kulma Y:n ympäri)


func _ready() -> void:
	add_to_group("minipeli")
	_juuri = get_parent()
	_cam = Camera3D.new()
	_cam.near = 0.06
	_cam.far = 3000.0
	add_child(_cam)
	_mina = Looks.make(self, Looks.player())
	_mina.set_meta("omat_kadet", true)
	_mina.play("Idle", 0.0)
	_mina.refresh_pose()
	for lr: String in ["_l", "_r"]:
		_olat[lr] = _mina.bone_position("upperarm" + lr)
	_olka0 = (_olat["_l"] + _olat["_r"]) / 2.0
	_kasivarsi = (_olat["_r"] as Vector3).distance_to(_mina.bone_position("lowerarm_r")) + _mina.bone_position("lowerarm_r").distance_to(_mina.bone_position("hand_r"))
	for l: String in ["neck_01", "Head"]:
		_marko0[l] = marko._overrides.get(l, [Vector3.UP, 0.0])
	_iholeimat()
	_mitat()
	_rajaukset()
	_silma = _rajat.lahi[0]
	_kohde = _rajat.lahi[1]
	_fov = _rajat.lahi[2]
	_suunta = _kulma(_kohde - _silma)
	_valo()
	_katse = _suu(sami) if sami != null else _s + Vector3(2, 0.4, 0)
	_kayttoliittyma()
	_cam.make_current()
	_kamera(0.0)
	_kadet(0.0)
	_korkeuskartta()
	_koht = Vector2(-0.1, 0.05)
	_gaze_t = randf_range(3.6, 5.0)
	_sano("Marko sai juuri leiman, ja muste on vielä märkää. Kostuta kämmen ja paina se leiman päälle.", 5.0)
	_huuda("juttu")


## Repliikki joltakulta, jolla on tähän hetkeen sanottavaa (HUUDOT on nimetty puhujittain).
func _huuda(laji: String, tod := 1.0, tarkea := false) -> void:
	var nimet: Array = (HUUDOT[laji] as Array).map(func(l: Array) -> String: return l[0])
	_huutelu.huutelijat = _puhujat.filter(func(h: Dictionary) -> bool: return str(h.nimi).to_lower() in nimet)
	_huutelu.huuda(laji, tod, tarkea)


func _valo() -> void:
	# Ilta-aurinko on lavan takana: himmeä täyttövalo kasvoille ja käsille ilman varjoa.
	var v := OmniLight3D.new()
	v.position = _rajat.koko[0] + Vector3(-0.25, 0.35, -0.1)
	v.light_color = Color(1.0, 0.92, 0.82)
	v.light_energy = 0.55
	v.light_specular = 0.25
	v.omni_range = 2.6
	v.shadow_enabled = false
	add_child(v)


func _kayttoliittyma() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_piirra)
	_root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouse:
			_raw = ev.position)
	_ui.add_child(_root)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_ui.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_raw = get_viewport().get_visible_rect().size * Vector2(0.72, 0.8)
	get_viewport().warp_mouse(_raw)
	for n: Node3D in [sami, minna, marko]:
		if n != null:
			_puhujat.append({"nimi": str(n.get_meta("nimi", "Teini")), "paikka": _juuri.to_global(_suu(n)), "mista": ""})
	_huutelu.rivit = HUUDOT
	_huutelu.yla_raja = 92.0


# --- Leima ihossa --------------------------------------------------------------------------------------------------------------

static var _kuvat := {}  # koodi -> leimasimen painopinta


## Leimasimen painopinta (r = muste): kaksi rengasta, lavan nimi kaarella, päivän koodi, aallot ja tähdet. Piirretään kerran
## SubViewportissa ja muutetaan mipmapilliseksi kuvaksi, jotta pieni leima ei välky.
func _leimasin(mat: Array) -> void:
	if _kuvat.has(day_stamp):
		for m: ShaderMaterial in mat:
			m.set_shader_parameter("kuva", _kuvat[day_stamp])
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var c := Control.new()
	c.size = Vector2(512, 512)
	c.draw.connect(_piirra_leimasin.bind(c))
	vp.add_child(c)
	for m: ShaderMaterial in mat:
		m.set_shader_parameter("kuva", vp.get_texture())
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var kuva := vp.get_texture().get_image()
	if kuva == null or kuva.is_empty():
		return
	kuva.generate_mipmaps()
	_kuvat = {day_stamp: ImageTexture.create_from_image(kuva)}
	for m: ShaderMaterial in mat:
		m.set_shader_parameter("kuva", _kuvat[day_stamp])
	vp.queue_free()


func _piirra_leimasin(c: Control) -> void:
	KorkkiKuva._fonts()
	var f: Font = KorkkiKuva._bold
	var v := Color.WHITE
	var k := Vector2(256, 256)
	c.draw_rect(Rect2(0, 0, 512, 512), Color.BLACK)
	c.draw_arc(k, 238.0, 0.0, TAU, 96, v, 15.0, true)
	c.draw_arc(k, 152.0, 0.0, TAU, 96, v, 6.0, true)
	var xf := Transform2D(0.0, k)
	KorkkiKuva.arc_text(c, xf, 193.0, "OULUJÄRVEN LAVA", f, 54, v, true)
	KorkkiKuva.arc_text(c, xf, 193.0, "VAALA", f, 54, v, false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var w := f.get_string_size(day_stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 108).x
	c.draw_string(f, k + Vector2(-w / 2.0, 30), day_stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 108, v)
	# Kaksi aaltoa numeron alla ja kuusi sen yllä: aihe ei ole symmetrinen, joten peilikuvan huomaa heti.
	for r in 2:
		var aalto := PackedVector2Array()
		for i in 25:
			var x := -82.0 + i * 164.0 / 24.0
			aalto.append(k + Vector2(x, 66.0 + r * 24.0 + 8.0 * sin(i * TAU / 8.0 + r)))
		c.draw_polyline(aalto, v, 9.0, true)
	for s: Array in [[-56.0, 1.0], [-20.0, 0.72]]:
		for j in 3:
			var y: float = -134.0 + j * 17.0 * s[1]
			var l: float = (13.0 + j * 8.0) * s[1]
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(s[0], y + 6.0 - 12.0 * s[1]), k + Vector2(s[0] + l, y + 18.0 * s[1]), k + Vector2(s[0] - l, y + 18.0 * s[1])]), v)
	c.draw_circle(k + Vector2(48, -104), 17.0, v)
	for a: float in [2.62, 0.52]:
		c.draw_circle(k + Vector2(cos(a), sin(a)) * 193.0, 10.0, v)


func _iholeimat() -> void:
	var kohina := NoiseTexture2D.new()
	kohina.width = 256
	kohina.height = 256
	kohina.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.045
	fn.fractal_octaves = 3
	kohina.noise = fn
	for n: String in ["leima", "kammen", "selka"]:
		var m := ShaderMaterial.new()
		m.shader = IHO
		m.set_shader_parameter("kohina", kohina)
		m.set_shader_parameter("maara", 0.0)
		m.set_shader_parameter("koko", PALA_R)
		m.render_priority = 1
		_mat[n] = m
	_leimasin(_mat.values())
	_leima = IhoKuva.tee(marko, "_l", 1, PALA_R, _mat.leima)
	_kammen = IhoKuva.tee(_mina, "_r", -1, PALA_R, _mat.kammen)
	_selka = IhoKuva.tee(_mina, "_l", 1, PALA_R, _mat.selka)


## Leiman paikka ja taso Markon kädessä sekä kuvan suunta: portsari löi leiman edestä, joten yläreuna on
## suunnilleen siellä, minne pelaajankin sormet osoittavat. Näin kämmeneen jäävä kuva on pystyssä.
func _mitat() -> void:
	marko.refresh_pose()
	var k := IhoKuva.kehys(marko, _leima, _juuri)
	_s = k[0]
	_su = k[1]
	_sv = k[2]
	_sn = k[3]
	var ylos := _vk().rotated(_sn, 0.1)
	var oikea := ylos.cross(_sn)
	_k_u = [Vector3(oikea.dot(_su), oikea.dot(_sv), 0.0) / LEIMA_D + Vector3(0, 0, 0.5), Vector3(-ylos.dot(_su), -ylos.dot(_sv), 0.0) / LEIMA_D + Vector3(0, 0, 0.5)]
	_mat.leima.set_shader_parameter("k_u", _k_u[0])
	_mat.leima.set_shader_parameter("k_v", _k_u[1])


## Kuvakoordinaatit uuteen ihoon: kohde painettu lähdettä vasten (kehykset [keski, u, v, ulos] samassa avaruudessa). Peilikuva syntyy
## itsestään, kun pinnat ovat vastakkain.
static func siirra(uv: Array, lahde: Array, kohde: Array) -> Array:
	var d: Vector3 = (kohde[0] as Vector3) - (lahde[0] as Vector3)
	var lu: Vector3 = lahde[1]
	var lv: Vector3 = lahde[2]
	var ku: Vector3 = kohde[1]
	var kv: Vector3 = kohde[2]
	var out := []
	for r: Vector3 in uv:
		out.append(Vector3(r.x * ku.dot(lu) + r.y * ku.dot(lv), r.x * kv.dot(lu) + r.y * kv.dot(lv), r.x * d.dot(lu) + r.y * d.dot(lv) + r.z))
	return out


# --- Kamera --------------------------------------------------------------------------------------------------------------------

func _suu(ch: Node3D) -> Vector3:
	return Pose.rel_xf(ch, _juuri) * ((ch.call("bone_position", "Head") as Vector3) + (ch.call("bone_delta", "Head") as Basis) * Vector3(0, -0.02, -0.09))


## Rajaukset lasketaan leiman ja kasvojen paikoista: koko (Markon kasvot ja käsi), paino (lähempää, kun Marko katsoo muualle) ja
## omat (omat kädet, taustalla lava).
func _rajaukset() -> void:
	var silma := _s + Vector3(-0.18, 0.36, -0.5)
	var kasvot := _suu(marko)
	var lahi := silma + Vector3(0.03, -0.01, 0.09)
	# Katse leiman ja kasvojen väliin: osuus kulmasta leimasta kasvoihin.
	var valiin := func(e: Vector3, osuus: float) -> Vector3:
		return e + (_s - e).normalized().slerp((kasvot - e).normalized(), osuus)
	_rajat = {
		"koko": [silma, valiin.call(silma, 0.47), 60.0],
		"lahi": [lahi, valiin.call(lahi, 0.06), 30.0],
		"paino": [lahi, valiin.call(lahi, 0.2), 50.0],
		"omat": [silma + Vector3(-0.03, 0.1, 0.01), silma + Vector3(-0.83, -0.16, 1.01), 54.0],
	}


func _rajaus() -> Array:
	if _phase != "kopio":
		return _rajat.omat if not _end_res.get("caught", false) and not _end_res.get("dry", false) else _rajat.koko
	if _alkuun > 0.45:
		return _rajat.lahi
	return _rajat.paino if _lift < 0.5 and _gaze == "away" and _end_res.is_empty() else _rajat.koko


static func _kulma(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _kamera(delta: float) -> void:
	var r := _rajaus()
	var u := 1.0 - exp(-4.5 * delta) if delta > 0.0 else 1.0
	_silma = _silma.lerp(r[0], u)
	_kohde = _silma + (_kohde - _silma).normalized().slerp(((r[1] as Vector3) - (r[0] as Vector3)).normalized(), u)
	_fov = lerpf(_fov, r[2], u)
	# Kaukana origosta kameran hidas liuku askeltaisi 2 mm:n välein: lopuksi suoraan perille.
	if _silma.distance_to(r[0]) < 0.004:
		_silma = r[0]
	var suunta := (_kohde - _silma).normalized()
	var maali: Vector3 = ((r[1] as Vector3) - (r[0] as Vector3)).normalized()
	if suunta.angle_to(maali) < 0.004:
		_kohde = _silma + maali
	_cam.transform = Transform3D(Basis.looking_at(_kohde - _silma, Vector3.UP), _silma)
	_cam.fov = _fov
	_suunta = lerp_angle(_suunta, _kulma(maali), u)


## Osoittimen säde pelin kehyksessä: [alku, suunta]. Aina koko-rajauksesta: muuten kameran liike painalluksen aikana liu'uttaisi kättä.
func _sade(p: Vector2) -> Array:
	var s := get_viewport().get_visible_rect().size
	var r: Array = _rajat.koko
	var h := tan(deg_to_rad(float(r[2]) / 2.0))
	var d := Vector3((p.x / s.x * 2.0 - 1.0) * h * s.x / s.y, (1.0 - p.y / s.y * 2.0) * h, -1.0)
	return [r[0], (Basis.looking_at((r[1] as Vector3) - (r[0] as Vector3), Vector3.UP) * d).normalized()]


func _ruutu(p: Vector3) -> Vector2:
	var l := _cam.transform.affine_inverse() * p
	var s := get_viewport().get_visible_rect().size
	if l.z > -0.02:
		return Vector2(-9999, -9999)
	var h := tan(deg_to_rad(_cam.fov / 2.0))
	return Vector2((l.x / -l.z / h / (s.x / s.y) + 1.0) * 0.5 * s.x, (1.0 - l.y / -l.z / h) * 0.5 * s.y)


# --- Säännöt -------------------------------------------------------------------------------------------------------------------

func wet() -> float:
	return clampf(1.0 - _t / DRY_T, 0.0, 1.0)


## Kämmenen osuma leimaan 0..1.
func osuma() -> float:
	return clampf(1.0 - (_koht.length() - 0.005) / 0.034, 0.0, 1.0)


func terava() -> float:
	return clampf(1.0 - _liuku.length() / 0.011, 0.0, 1.0)


func _process(delta: float) -> void:
	if _done:
		return
	delta = minf(delta, 0.1)
	_alkuun = maxf(0.0, _alkuun - delta)
	_t += delta if _alkuun <= 0.0 else 0.0
	_pt += delta
	_viesti_t = maxf(0.0, _viesti_t - delta)
	_huutelu.askel(delta)
	if Lopetus.pyydetty(_end_t < 0.0):
		_finish(_end_res if _end_t >= 0.0 else {"ok": false, "caught": false, "aborted": true})
		return
	_alas = (testi_alas == 1) if testi_alas >= 0 else (Input.is_action_pressed("interact") or Settings.hiiri_alhaalla())
	if _phase == "kopio":
		if Input.is_action_just_pressed("jump") or Syote.klikattu("jump"):
			kostuta()
		if Input.is_action_just_pressed("bell"):
			harhauta()
		_katseet(delta)
		_kopio(delta)
	elif _phase == "peili":
		_peilaus(delta)
		if Input.is_action_just_pressed("jump") or Syote.klikattu("jump"):
			accept()
	else:
		_end_t += delta
		if _end_t > 6.0 or (_end_t > 1.2 and _alas and not _oli_alas):
			_finish(_end_res)
			return
	_oli_alas = _alas
	_marko(delta)
	_kamera(delta)
	_kadet(delta)
	_iho()
	_ohje()
	_root.queue_redraw()


## Kostuttaa kämmenen: käsi käy suun edessä.
func kostuta() -> void:
	if _phase != "kopio" or _nuolu >= 0.0 or _kosketus:
		return
	_nuolu = 0.0
	_nuollut = false


## Harhautus: Marko katsoo muualle. Kolmas kerta ei enää mene läpi.
func harhauta() -> void:
	if _phase != "kopio" or _harha > 0.0:
		return
	_harha_n += 1
	if _harha_n > HARHAT.size():
		_sano("Sää: \"Kato, joutsen!\"", 2.0)
		_huuda("harha3", 1.0, true)
		return
	_sano("Sää: \"%s\"" % HARHAT[_harha_n - 1], 2.4)
	_harha = [4.2, 2.8][_harha_n - 1]
	_gaze = "away"
	_gaze_t = _harha
	_susp = maxf(0.0, _susp - 0.25)
	_huuda("harha1", 1.0, true)


func _katseet(delta: float) -> void:
	if _alkuun > 0.0:
		return
	_harha = maxf(0.0, _harha - delta)
	_gaze_t -= delta
	if _gaze_t > 0.0:
		return
	match _gaze:
		"away":
			_gaze = "warn"
			_gaze_t = 0.75
		"warn":
			_gaze = "look"
			_gaze_t = randf_range(1.1, 1.7)
			_huuda("katsoo", 0.6)
		_:
			_gaze = "away"
			_gaze_t = randf_range(3.0, 5.2)
			_huuda("juttu", 0.85)


func _kopio(delta: float) -> void:
	_moist = maxf(0.0, _moist - delta * 0.07)
	if _nuolu >= 0.0:
		_nuolu += delta
		if _nuolu > 0.5 and not _nuollut:
			_nuollut = true
			_moist = minf(1.7, _moist + 0.95)
			Sfx.play("roiske", -16.0, 1.9)
			Roiskeet.polly3d(self, _silma + (_kohde - _silma).normalized() * 0.2 + Vector3(0, -0.09, 0), Color(0.88, 0.95, 0.95, 0.7), 7, 0.35, 0.006, false, -4.0, 0.4)
			if _moist > 1.2:
				_sano("Kämmen valuu räkää. Muste leviää, jos painat nyt.", 2.6)
			_huuda("nuolu", 0.4)
		if _nuolu > 1.05:
			_nuolu = -1.0
	# Osoitin leiman tasoon.
	var maali := testi_kohta
	if maali == Vector2.INF:
		var ak := Vector2(Input.get_axis("left", "right"), Input.get_axis("forward", "back"))
		_raw = (_raw + ak * delta * 420.0).clamp(Vector2.ZERO, _root.size)
		var r := _sade(_raw)
		var o: Vector3 = r[0]
		var d: Vector3 = r[1]
		var t := (_s - o).dot(_sn) / minf(d.dot(_sn), -0.15)
		var p := o + d * clampf(t, 0.05, 1.2) - _s
		maali = Vector2(p.dot(_su), p.dot(_sv))
	maali = maali.limit_length(0.12)
	var hetki := Vector2(sin(_t * 5.1), cos(_t * 4.3)) * (0.0009 + drunk * 0.007) + Vector2(sin(_t * 1.7), cos(_t * 2.1)) * drunk * 0.01
	# Iho pitää: painettuna käsi seuraa osoitinta laiskasti.
	_koht = _koht.lerp(maali + hetki, 1.0 - exp(-delta * (3.0 if _kosketus else 13.0)))
	var painaa := _alas and _nuolu < 0.0
	_lift = move_toward(_lift, 0.0 if painaa else 1.0, delta * (4.5 if painaa else 3.6))
	var ennen := _kosketus
	_kosketus = _lift < 0.06 and _nuolu < 0.0
	var os := osuma()
	if _kosketus and os > 0.1:
		if not ennen:
			Sfx.play("cloth", -14.0, 1.5)
			if _eka == Vector2.INF:
				_eka = _koht
		_press_t += delta
		var irtoaa := wet() * (0.3 + 0.7 * minf(_moist, 1.0)) * (0.35 + 0.65 * os)
		var lisa := minf(irtoaa * delta * 1.1, 1.0 - _acc)
		_acc += lisa
		_osuma_i += os * lisa
		_marka_i += maxf(0.0, _moist - 1.1) * lisa
		var siirtyma := _koht - _eka
		if siirtyma.length() > _liuku.length():
			_liuku = siirtyma
		if _acc < 1.0:
			_kam_uv = siirra(_k_u, IhoKuva.kehys(marko, _leima, _juuri), IhoKuva.kehys(_mina, _kammen, _juuri))
	var rate := -0.4
	if _kosketus:
		rate = {"look": 1.1, "warn": 0.3}.get(_gaze, 0.06)
	elif _gaze == "look" and _koht.length() < 0.07:
		rate = 0.35
	var s0 := _susp
	_susp = clampf(_susp + rate * delta, 0.0, 1.0)
	if s0 < 0.55 and _susp >= 0.55:
		_huuda("epaily", 1.0, true)
	if _susp >= 1.0:
		_jai_kiinni()
		return
	if ennen and not _kosketus:
		_irrota()
	elif wet() <= 0.0 and not _kosketus:
		if _acc >= MIN_Q:
			_peiliin()
		else:
			_loppu({"ok": false, "caught": false, "dry": true}, "kuiva")


func _irrota() -> void:
	Sfx.play("paperi", -15.0, 1.6)
	if _acc < MIN_Q:
		_eka = Vector2.INF
		_liuku = Vector2.ZERO
		_acc = 0.0
		_osuma_i = 0.0
		_marka_i = 0.0
		_sano("Ei tarttunut. " + ("Kostuta kämmen ensin." if _moist < 0.25 else "Osu leiman päälle ja paina pitkään."), 2.6)
	elif _acc < RIITTAA:
		_sano("Vasta haalea jälki. Paina uudestaan samaan kohtaan, niin se tummuu.", 3.0)
	else:
		_peiliin()


## Liian märkä kämmen levittää: 0..0,6.
func _levia() -> float:
	return clampf(_marka_i / maxf(_acc, 0.001), 0.0, 0.6)


## Kopion laatu ennen kääntöä.
func laatu() -> float:
	if _acc <= 0.0:
		return 0.0
	var os := _osuma_i / _acc
	var levia := _levia()
	return clampf(_acc * (0.35 + 0.65 * os) * (0.42 + 0.58 * terava()) * (1.0 - levia), 0.0, 1.0)


func _peiliin() -> void:
	_q = laatu()
	_phase = "peili"
	_pt = 0.0
	_mirror = true
	_kosketus = false
	_nuolu = -1.0
	_peili_lahto = wet()
	_oma_valys()
	Sfx.palaute("mittari_ylos")
	_sano("Peilikuva! Paina kämmen vielä toisen käden selkään, niin leima kääntyy oikein päin.", 5.0)
	_huuda("peili", 0.7, true)


func _jai_kiinni() -> void:
	_gaze = "look"
	Sfx.palaute("havio")
	_loppu({"ok": false, "caught": true}, "kiinni")


# --- Kääntö toiseen käteen --------------------------------------------------------------------------------------------------------

func _peilaus(delta: float) -> void:
	var painaa := _alas and _pt > 0.7
	if _peili < 0.0 and painaa and not _oli_alas:
		_peili = 0.0
		Sfx.play("cloth", -14.0, 1.3)
	if _peili < 0.0:
		return
	_k = move_toward(_k, 1.0, delta * 3.2)
	if _k < 1.0:
		return
	if painaa and _peili < PEILI_S * 1.3:
		_peili += delta
	else:
		flip()


## Toinen painallus valmis: kuva kääntyy oikein päin, mutta haalistuu.
func flip() -> void:
	if _phase != "peili" or not _mirror:
		return
	var x := maxf(_peili, 0.0) / PEILI_S
	var tq := 1.0
	if x < PEILI_HYVA.x:
		tq = clampf(x / PEILI_HYVA.x, 0.0, 1.0)
	elif x > PEILI_HYVA.y:
		tq = clampf(1.0 - (x - PEILI_HYVA.y) / 0.5, 0.0, 1.0)
		_liuku += _liuku.normalized() * 0.006 * (1.0 - tq) if _liuku.length() > 0.0 else Vector2(0.005, 0.002) * (1.0 - tq)
	_kam_uv_selka()
	_q = clampf(_q * (0.45 + 0.55 * tq) * (0.7 + 0.3 * _peili_lahto), 0.0, 1.0)
	_mat.selka.set_shader_parameter("maara", 0.34 + 0.6 * _q)  # haaleakin jälki erottuu
	_mirror = false
	Sfx.play("paperi", -13.0, 1.4)
	if _q >= 0.55:
		Riemu.juhli(self, [], 1, 2.0)
		Sfx.palaute("onnistuminen")
	_loppu({"ok": true, "q": _q, "mirrored": false}, "hyva" if _q >= 0.55 else "haalea")


func _kam_uv_selka() -> void:
	var uv := siirra(_kam_uv, IhoKuva.kehys(_mina, _kammen, _juuri), IhoKuva.kehys(_mina, _selka, _juuri))
	_mat.selka.set_shader_parameter("k_u", uv[0])
	_mat.selka.set_shader_parameter("k_v", uv[1])
	_mat.selka.set_shader_parameter("ote_sade", 0.034)


## Jättää kopion peilikuvaksi.
func accept() -> void:
	if _phase != "peili" or _peili >= 0.0:
		return
	_loppu({"ok": true, "q": _q, "mirrored": true}, "peilina")


func _loppu(res: Dictionary, huuto: String) -> void:
	_phase = "loppu"
	_pt = 0.0
	_end_res = res
	_end_t = 0.0
	_viesti_t = 0.0
	_huutelu.ika = 99.0  # lopputulos menee edellisen repliikin ohi
	_huuda(huuto, 1.0, true)


func _finish(res: Dictionary) -> void:
	if _done:
		return
	_done = true
	_marko_ennalleen()
	finished.emit(res)
	queue_free()


# --- Marko ---------------------------------------------------------------------------------------------------------------------

## Katse kääntyy kohteesta toiseen: puolet kaulasta, puolet päästä. Hartiat pysyvät, koska kädet ovat tangossa.
func _marko(delta: float) -> void:
	var kohde: Vector3
	var kiinni: bool = _end_res.get("caught", false)
	if kiinni or (_phase == "kopio" and _gaze != "away"):
		kohde = _silma
		if _susp > 0.4 and _kosketus and not kiinni:
			kohde = _s
	elif _harha > 0.0:
		kohde = _s + Vector3(3.2, 0.5, -1.2)
	else:
		kohde = _suu(sami) if sami != null else _s + Vector3(2, 0.4, 0)
	_katse = _katse.lerp(kohde, 1.0 - exp(-delta * (3.6 if _gaze == "warn" and not kiinni else 7.0)))
	var inv := Pose.rel_xf(marko, _juuri).affine_inverse()
	var paa: Vector3 = marko.bone_position("Head") + Vector3(0, 0.06, 0)
	var d := (inv * _katse) - paa
	var yaw := clampf(_kulma(d), -1.3, 1.3)
	var pitch := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.35)
	marko.set_override("neck_01", Vector3.UP, yaw * 0.5)
	var paan := _paan_akseli(yaw * 0.5, pitch)
	marko.set_override("Head", paan[0], paan[1])


## Pään kierto yhtenä akselina ja kulmana: ensin nyökkäys, sitten kääntö.
static func _paan_akseli(yaw: float, pitch: float) -> Array:
	var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
	var a := q.get_angle()
	return [Vector3.UP, 0.0] if a < 0.001 else [q.get_axis(), wrapf(a, -PI, PI)]


func _marko_ennalleen() -> void:
	if not is_instance_valid(marko):
		return
	for l: String in _marko0:
		marko.set_override(l, _marko0[l][0], _marko0[l][1])
	if _leima.has("mi") and is_instance_valid(_leima.mi):
		_leima.mi.queue_free()


# --- Omat kädet ----------------------------------------------------------------------------------------------------------------

## Käsi niin, että ihokuvan keskikohta on pisteessä p, iho osoittaa suuntaan ulos ja sormet suuntaan v.
static func kasi_asento(pala: Dictionary, p: Vector3, ulos: Vector3, v: Vector3, s: float) -> Transform3D:
	var n := ulos.normalized()
	var vo := (v - n * v.dot(n)).normalized()
	var pv: Vector3 = pala.v
	var pn: Vector3 = pala.ulos
	var b := Basis(vo, n, vo.cross(n)) * Basis(pv, pn, pv.cross(pn)).inverse()
	return Transform3D(b, p - b * (pala.keski as Vector3) * s)


## Kädet paikoilleen: {"_r": [käden asento, kyynärpään suunta]}. Hartiat kurottavat, jos käsi ei muuten yletä.
func _vie(kadet: Dictionary) -> void:
	for kierros in 2:
		for lr: String in kadet:
			var d: Vector3 = (kadet[lr][0] as Transform3D).origin - _mina.transform * (_olat[lr] as Vector3)
			var yli := d.length() - _kasivarsi * 0.94
			if yli > 0.0:
				_mina.position += d.normalized() * yli
	var inv := _mina.transform.affine_inverse()
	for lr: String in kadet:
		var h: Transform3D = kadet[lr][0]
		_mina.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * h.origin, inv * (kadet[lr][1] as Vector3))
		_mina.set_ik_orient("arm" + lr, (inv.basis * h.basis).orthonormalized(), 1.0)


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u))


## Omien sormien suunta Markon käden selällä: hänen ranteestaan kohti mopon keskiviivaa, koska käsi tulee pelaajan oikealta.
func _vk() -> Vector3:
	return -_sv * cos(_kulma_k) + _su * sin(_kulma_k)


const KASI_V := Vector3(-0.1, -0.15, -0.38)  # omien käsien paikat silmästä vartalon kehyksessä (kääntö toiseen käteen)
const VART := Vector3(0, -0.23, 0.05)  # hartioiden keskikohta silmästä
## Asennot haettu niin, että nivelet pysyvät rajoissa (testin --osa=mitat): kopio ja kääntö.
var _pv := Vector3(0.02, -0.2, -0.37)  # vasen käsi, kun oikea on sen päällä
var _kulma_v := 0.5  # vasemman käden sormet oikealle ja oikean vasemmalle (rad), kun kämmen on kämmenselän päällä
var _kulma_o := 0.7
var _vart_y := 0.25  # vartalon kierto katseen suunnasta
const KASI_O := Vector3(0.13, -0.15, -0.38)
var _kyyn := Vector3(0.6, -0.5, -0.1)  # oikean kyynärpään suunta silmästä vartalon kehyksessä
var _rako2 := 0.012  # kämmenen ja vasemman kämmenselän väli painettuna


## Oikean käden asento Markon käden päällä kohdassa koht, nosto metreinä.
func _paalla(koht: Vector2, nosto: float) -> Transform3D:
	var p := _s + _su * koht.x + _sv * koht.y + _sn * nosto
	return kasi_asento(_kammen, p, -_sn, _vk(), _kammen.s)


func _kadet(delta: float) -> void:
	var u0 := 1.0 - exp(-5.0 * delta)
	_vart_y = lerpf(_vart_y, 0.25 if _phase == "kopio" else 0.0, u0)
	_kyyn = _kyyn.lerp(Vector3(0.6, -0.5, -0.1) if _phase == "kopio" else Vector3(0.75, -0.3, -0.1), u0)
	var k := Basis(Vector3.UP, _suunta)
	var b := k * Basis(Vector3.UP, _vart_y) * Basis(Vector3.RIGHT, -0.32)
	_mina.transform = Transform3D(b, _silma + k * VART - b * _olka0)
	var sk: Skeleton3D = _mina.skeleton
	for luu: String in ["neck_01", "thigh_l", "thigh_r"]:
		var i := sk.find_bone(luu)
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		if luu == "neck_01":
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * -0.4)
	var kb := _cam.basis
	var kyyn_r := _silma + k * _kyyn
	var kyyn_l := _silma + k * Vector3(-0.5, -0.62, 0.05)
	var lepo_l := kasi_asento(_selka, _silma + k * Vector3(-0.2, -0.75, -0.05), k * Vector3(-1, 0.2, 0), k * Vector3(0, -1, -0.25), _selka.s)
	if _phase == "kopio" or not _end_res.get("ok", true):
		var h := _paalla(_koht, _nosto(_koht) + 0.085 * smoothstep(0.0, 1.0, _lift))
		# Kaukana leimasta käsi odottaa kameran oikeassa alakulmassa, niin leima näkyy.
		var sivussa := smoothstep(0.05, 0.115, _koht.length()) * smoothstep(0.3, 1.0, _lift)
		h = _vali(h, kasi_asento(_kammen, _silma + kb * Vector3(0.27, -0.2, -0.42), kb * Vector3(-0.75, 0.3, 0.6), kb * Vector3(-0.7, 0.7, -0.3), _kammen.s), sivussa)
		if not _end_res.is_empty():  # jäi kiinni tai kuivui: käsi pois
			h = _vali(h, kasi_asento(_kammen, _silma + k * Vector3(0.26, -0.3, -0.34), k * Vector3(-0.3, -0.3, -1), k * Vector3(-0.2, 1, -0.2), _kammen.s), smoothstep(0.0, 0.35, _end_t))
		elif _nuolu >= 0.0:
			var u := smoothstep(0.0, 0.4, _nuolu) * (1.0 - smoothstep(0.62, 1.05, _nuolu))
			var suu := _silma + kb * Vector3(0.02, -0.075 + 0.035 * smoothstep(0.35, 0.62, _nuolu), -0.17)
			h = _vali(h, kasi_asento(_kammen, suu, kb * Vector3(-0.2, 0.3, 1.0), kb * Vector3(-0.7, 0.8, -0.1), _kammen.s), u)
		_vie({"_l": [lepo_l, kyyn_l], "_r": [h, kyyn_r]})
		_mina.set_open_hand("_r", 0.75, true)
		return
	# Omat kädet vyötärön yllä: vasemman selkä ja oikean kämmen ylös kasvoihin päin, sormet eteen (ranteet suorassa).
	var kk := smoothstep(0.0, 1.0, _k)
	var pv := _silma + k * KASI_V.lerp(_pv, kk)
	var po := _silma + k * KASI_O
	var ylos := k * Vector3(0, 0.84, 0.54).normalized()
	var tulo := smoothstep(0.0, 0.55, _pt) if _phase == "peili" else 1.0
	var eteen := k * Vector3(0, 0.54, -0.84).normalized()
	var hv := kasi_asento(_selka, pv, ylos, eteen.rotated(ylos, -lerpf(0.2, _kulma_v, kk)), _selka.s)
	var ho := kasi_asento(_kammen, po, ylos, eteen.rotated(ylos, 0.5), _kammen.s)
	if _phase == "loppu" and not _mirror:
		# Valmis leima esille: vasen käsi keskelle ja lähemmäs, oikea laskee pois.
		_k = 1.0 - smoothstep(0.0, 0.45, _end_t)
		var esiin := _silma + k * Vector3(-0.01, -0.1, -0.33)
		hv = _vali(hv, kasi_asento(_selka, esiin, k * Vector3(0.05 * sin(_end_t * 1.6), 0.55, 0.85), k * Vector3(0.5, 0.65, -0.5), _selka.s), smoothstep(0.1, 0.7, _end_t))
		ho = _vali(ho, kasi_asento(_kammen, _silma + k * Vector3(0.3, -0.6, -0.2), ylos, k * Vector3(-0.1, 0.0, -1.0), _kammen.s), smoothstep(0.3, 0.8, _end_t))
	elif _phase == "loppu":
		var esiin := _silma + k * Vector3(0.04, -0.1, -0.33)
		ho = _vali(ho, kasi_asento(_kammen, esiin, k * Vector3(0, 0.55, 0.85), k * Vector3(-0.1, 0.7, -0.5), _kammen.s), smoothstep(0.1, 0.7, _end_t))
		hv = _vali(hv, lepo_l, smoothstep(0.1, 0.6, _end_t))
	if _k > 0.0:
		# Kämmen kääntyy peukalo ylhäällä ja painuu vasemman käden selkään.
		var maali := kasi_asento(_kammen, pv + ylos * _rako2, -ylos, eteen.rotated(ylos, _kulma_o), _kammen.s)
		var syrja := kasi_asento(_kammen, _silma + k * Vector3(0.06, -0.12, -0.36), k * Vector3(-1, 0.1, 0), k * Vector3(-0.1, 0.5, -0.8), _kammen.s)
		ho = _vali(ho, syrja, smoothstep(0.0, 1.0, _k * 2.0)) if _k < 0.5 else _vali(syrja, maali, smoothstep(0.0, 1.0, _k * 2.0 - 1.0))
	if tulo < 1.0:
		hv = _vali(lepo_l, hv, tulo)
		ho = _vali(_paalla(_koht, _nosto(_koht) + 0.085), ho, tulo)
	_vie({"_l": [hv, kyyn_l], "_r": [ho, kyyn_r]})
	_mina.set_open_hand("_r", 0.8, true)
	_mina.set_open_hand("_l", 0.8, true)


const LUUT := ["hand", "thumb_01", "thumb_02", "thumb_03", "index_01", "index_02", "index_03", "middle_01", "middle_02", "middle_03",
	"ring_01", "ring_02", "ring_03", "pinky_01", "pinky_02", "pinky_03"]
const RUUTU := 0.007


## Käden verkon pisteet tasossa: x, y = u- ja v-suunta, z = normaalin suunta (m), keskikohdasta.
func _tasossa(ch: Node3D, lr: String, kyynar: bool, keski: Vector3, u: Vector3, v: Vector3, n: Vector3) -> PackedVector3Array:
	var luut: Array = LUUT.map(func(l: String) -> String: return l + lr)
	if kyynar:
		luut.append("lowerarm" + lr)
	var out := PackedVector3Array()
	for p in Pose.limb_points(ch, _juuri, luut, 1):
		var d: Vector3 = p - keski
		out.append(Vector3(d.dot(u), d.dot(v), d.dot(n)))
	return out


static func _katto(pisteet: PackedVector3Array) -> Dictionary:
	var out := {}
	for p in pisteet:
		var r := Vector2i(roundi(p.x / RUUTU), roundi(p.y / RUUTU))
		out[r] = maxf(out.get(r, -1.0), p.z)
	return out


## Paljonko ylempää kättä nostetaan, ettei se mene alemman sisään, kun sitä siirretään tasossa. Iho antaa periksi: ylimmät 3 % saavat
## painua kiinni.
static func _valys(katto: Dictionary, omat: PackedVector3Array, siirto: Vector2) -> float:
	var nosto: Array[float] = []
	for q in omat:
		var r := Vector2i(roundi((q.x + siirto.x) / RUUTU), roundi((q.y + siirto.y) / RUUTU))
		if katto.has(r):
			nosto.append(float(katto[r]) - q.z)
	nosto.sort()
	return nosto[int(nosto.size() * 0.97)] if nosto.size() > 20 else 0.004


## Nostokartta: kämmen Markon käden päällä eri kohdissa, sekä oikea kämmen vasemman käden päällä.
func _korkeuskartta() -> void:
	_korkeudet.clear()
	if DisplayServer.get_name() == "headless":
		return
	var katto := _katto(_tasossa(marko, "_l", true, _s, _su, _sv, _sn))
	_lift = 1.0
	_koht = Vector2.ZERO
	_korkeudet = {}
	_kadet(0.0)
	_mina.set_open_hand("_r", 0.75, true)
	_mina.refresh_pose()
	var ku: Vector3 = IhoKuva.kehys(_mina, _kammen, _juuri)[0]
	var omat := _tasossa(_mina, "_r", false, ku, _su, _sv, _sn)
	for ix in range(-2, 3):
		for iy in range(-2, 3):
			_korkeudet[Vector2i(ix, iy)] = _valys(katto, omat, Vector2(ix, iy) * 0.05)


## Kämmenen ja oman kämmenselän väli toisessa painalluksessa, laskettuna käännön loppuasennosta.
func _oma_valys() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vanha := [_k, _pt]
	_k = 1.0
	_pt = 9.0
	for i in 2:
		_kadet(1.0)
		_mina.refresh_pose()
		var s: Array = IhoKuva.kehys(_mina, _selka, _juuri)
		var katto := _katto(_tasossa(_mina, "_l", true, s[0], s[1], s[2], s[3]))
		_rako2 += _valys(katto, _tasossa(_mina, "_r", false, s[0], s[1], s[2], s[3]), Vector2.ZERO)
	_k = vanha[0]
	_pt = vanha[1]


func _nosto(koht: Vector2) -> float:
	if _korkeudet.is_empty():
		return 0.012
	var g := (koht / 0.05).clamp(Vector2(-2, -2), Vector2(1.999, 1.999))
	var i := Vector2i(floori(g.x), floori(g.y))
	var f := g - Vector2(i)
	return lerpf(lerpf(_korkeudet[i], _korkeudet[i + Vector2i(1, 0)], f.x), lerpf(_korkeudet[i + Vector2i(0, 1)], _korkeudet[i + Vector2i(1, 1)], f.x), f.y)


## Musteen määrä ja kosteus ihokuviin.
func _iho() -> void:
	var m: ShaderMaterial = _mat.leima
	m.set_shader_parameter("maara", clampf(0.96 - 0.3 * _acc, 0.0, 1.0))
	m.set_shader_parameter("marka", 0.32 * wet())
	m = _mat.kammen
	var jaljella := 1.0 if _mirror else 0.45
	m.set_shader_parameter("maara", (0.26 + 0.7 * _acc) * jaljella if _acc > 0.02 else 0.0)
	m.set_shader_parameter("marka", clampf(_moist, 0.0, 1.0) * (1.0 if _phase == "kopio" else 0.35))
	m.set_shader_parameter("ote_sade", 0.034)
	if _acc > 0.0:
		m.set_shader_parameter("k_u", _kam_uv[0])
		m.set_shader_parameter("k_v", _kam_uv[1])
		var a: Vector3 = _k_u[0]
		var b: Vector3 = _k_u[1]
		var suttu := Vector2(a.x * _liuku.x + a.y * _liuku.y, b.x * _liuku.x + b.y * _liuku.y)
		var levia := _levia() * 0.06
		for n: String in ["kammen", "selka"]:
			_mat[n].set_shader_parameter("suttu", suttu)
			_mat[n].set_shader_parameter("leviama", levia)


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------------------

func _sano(t: String, s := 3.0) -> void:
	_viesti = t
	_viesti_t = s


func _ohje() -> void:
	var pois := "%s lopeta" % Lopetus.cap()
	match _phase:
		"kopio":
			var t := "[Hiiri] vie kämmen leimalle   %s pidä pohjassa: paina   %s kostuta kämmen" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("jump", "Hiiri oikea")]
			if _harha_n < HARHAT.size():
				t += "   %s harhauta" % Settings.cap("bell")
			_keys.set_text(t + "   " + pois)
		"peili":
			_keys.set_text("%s pidä pohjassa: käsi toiseen käteen, irrota vihreällä   %s jätä peilikuvaksi   %s" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("jump", "Hiiri oikea"), pois])
		_:
			_keys.set_text("%s jatka" % Settings.cap("interact") if _end_t > 0.8 else "")


func _palkki(c: Control, at: Vector2, w: float, nimi: String, arvo: float, vari: Color) -> void:
	var f := ThemeDB.fallback_font
	c.draw_string(f, at + Vector2(0, 13), nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, KERMA)
	var r := Rect2(at + Vector2(0, 20), Vector2(w, 12))
	MG.box(c, r.grow(2), Color(0.03, 0.02, 0.05), 5)
	if arvo > 0.02:
		MG.box(c, Rect2(r.position, Vector2(w * clampf(arvo, 0.0, 1.0), 12)), vari, 4)


func _piirra() -> void:
	var c := _root
	var w := c.size.x
	var h := c.size.y
	var f := ThemeDB.fallback_font
	var esteet: Array[Rect2] = []
	# Markon kasvot ja kädet eivät saa jäädä kuplan alle.
	var paa := _suu(marko)
	if _phase == "kopio":
		esteet.append(Huutelu.este(_cam, [_juuri.to_global(paa + Vector3(0, 0.2, 0)), _juuri.to_global(paa - Vector3(0, 0.14, 0))], 70.0, c.size))
		esteet.append(Huutelu.este(_cam, [_juuri.to_global(_s)], 130.0, c.size))
	else:
		esteet.append(Rect2(w * 0.34, h * 0.4, w * 0.5, h * 0.5))
	for n: Node3D in [sami, minna]:  # eikä muiden kasvot
		if n != null:
			var q := _ruutu(_suu(n))
			if Rect2(Vector2.ZERO, c.size).has_point(q):
				esteet.append(Rect2(q - Vector2(48, 60), Vector2(96, 110)))
	if _phase == "kopio":
		var r := Rect2(24, h - 292.0, 250, 148)
		MG.sign(c, r, "", INK, KERMA, 18, VIOLETTI.lightened(0.25))
		_palkki(c, r.position + Vector2(18, 12), 214, "Muste märkää", wet(), VIOLETTI.lightened(0.1) if wet() > 0.3 else Color(0.85, 0.45, 0.35))
		var liikaa := _moist > 1.15
		_palkki(c, r.position + Vector2(18, 54), 214, "Kämmen liian märkä" if liikaa else "Kämmen kostea", minf(_moist, 1.0), Color(0.95, 0.72, 0.3) if liikaa else Color(0.55, 0.85, 0.92))
		_palkki(c, r.position + Vector2(18, 96), 214, "Markon epäily", _susp, Color(0.95, 0.75, 0.28).lerp(Color(0.95, 0.25, 0.18), _susp))
		esteet.append(r)
		_tahtain(c)
		# Markon katse: merkki pään vieressä, kun hän alkaa kääntyä.
		if _gaze != "away":
			var q := _ruutu(paa + Vector3(0.0, 0.16, 0.0)) + Vector2(86, 10)
			var katsoo := _gaze == "look"
			MG.box(c, Rect2(q - Vector2(22, 25), Vector2(44, 50)), Color(0.85, 0.2, 0.15) if katsoo else Color(0.98, 0.82, 0.3), 10, 6, INK, 3)
			c.draw_string(f, q + Vector2(-22, 14), "!" if katsoo else "?", HORIZONTAL_ALIGNMENT_CENTER, 44, 38, Color.WHITE if katsoo else INK)
	elif _phase == "peili":
		_piirra_peili(c, w, h, f)
	elif _end_t > 0.5:
		esteet.append(_piirra_tulos(c, f))
	if _viesti_t > 0.0:
		var tw := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 44.0
		var r := Rect2((w - tw) / 2.0, h - 112.0, tw, 42.0)
		MG.box(c, r, Color(INK, 0.9), 10, 0, VIOLETTI, 2)
		c.draw_string(f, r.position + Vector2(0, 28), _viesti, HORIZONTAL_ALIGNMENT_CENTER, tw, 20, Color(1.0, 0.95, 0.8))
		esteet.append(r)
	_huutelu.piirra(c, _cam, esteet, _phase)


## Leiman paikka käden alla: rengas täyttyy, kun muste tarttuu. Piste on oman kämmenen keskikohta.
func _tahtain(c: Control) -> void:
	if _nuolu >= 0.0:
		return
	var k := _ruutu(_s)
	var sade := k.distance_to(_ruutu(_s + _cam.basis.x * LEIMA_D * 0.62))
	var oma := _ruutu(_s + _su * _koht.x + _sv * _koht.y)
	var os := osuma()
	var hyva := os > 0.8
	c.draw_arc(k, sade, 0.0, TAU, 56, Color(0.05, 0.03, 0.08, 0.55), 7.0, true)
	c.draw_arc(k, sade, 0.0, TAU, 56, Color(1, 1, 1, 0.75), 2.5, true)
	if _acc > 0.0:
		c.draw_arc(k, sade + 7.0, -PI / 2.0, -PI / 2.0 + TAU * _acc, 56, Color(0.5, 0.92, 0.42) if terava() > 0.6 else Color(1.0, 0.7, 0.3), 6.0, true)
	c.draw_circle(oma, 7.0, Color(0.05, 0.03, 0.08, 0.7))
	c.draw_circle(oma, 5.0, Color(0.5, 0.95, 0.42) if hyva else Color(1.0, 0.82, 0.35))
	if _kosketus:
		var t := "älä liikuta" if terava() < 0.75 else ("pidä paikallaan" if _acc < 0.98 else "valmis, irrota!")
		var f := ThemeDB.fallback_font
		for o: Array in [[true, Color(0.05, 0.03, 0.08)], [false, Color.WHITE]]:
			var at := k + Vector2(-110, -sade - 18.0)
			if o[0]:
				c.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_CENTER, 220, 19, 7, o[1])
			else:
				c.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_CENTER, 220, 19, o[1])


func _piirra_peili(c: Control, w: float, h: float, f: Font) -> void:
	if _pt < 0.6:
		return
	if _peili < 0.0:
		MG.sign(c, Rect2(w / 2.0 - 150, 24, 300, 46), "PEILIKUVA  %d %%" % roundi(_q * 100.0), Color(0.55, 0.12, 0.1), KERMA, 25, Color(1.0, 0.85, 0.7))
		return
	var r := Rect2(w / 2.0 - 210.0, h - 158.0, 420.0, 22.0)
	MG.box(c, r.grow(8), Color(INK, 0.92), 10, 0, VIOLETTI, 2)
	MG.box(c, r, Color(0.24, 0.22, 0.3), 5)
	var pit := r.size.x / 1.3
	MG.box(c, Rect2(r.position + Vector2(PEILI_HYVA.x * pit, 0), Vector2((PEILI_HYVA.y - PEILI_HYVA.x) * pit, r.size.y)), Color(0.36, 0.75, 0.36), 3)
	var x := minf(_peili / PEILI_S, 1.3) * pit
	MG.box(c, Rect2(r.position + Vector2(0, 7), Vector2(maxf(x, 6.0), 8)), Color(1.0, 0.95, 0.75), 3)
	c.draw_line(r.position + Vector2(x, -7), r.position + Vector2(x, r.size.y + 7), Color.WHITE, 4.0)
	c.draw_string(f, r.position + Vector2(8, -14), "haalea", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, KERMA)
	c.draw_string(f, r.position + Vector2(-8, -14), "suttu", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, 16, KERMA)


func _piirra_tulos(c: Control, f: Font) -> Rect2:
	var otsikko := ""
	var rivi := ""
	var vari := Color(0.2, 0.48, 0.26)
	if _end_res.get("caught", false):
		otsikko = "JÄIT KIINNI!"
		rivi = "Marko tönäisee kätesi pois."
		vari = Color(0.62, 0.14, 0.1)
	elif _end_res.get("dry", false):
		otsikko = "MUSTE KUIVUI"
		rivi = "Enää ei tartu mitään."
		vari = Color(0.45, 0.4, 0.34)
	elif _end_res.get("mirrored", false):
		otsikko = "PEILIKUVA  %d %%" % roundi(_q * 100.0)
		rivi = "Menee, jos portsari ei lue."
		vari = Color(0.62, 0.4, 0.1)
	elif _q >= 0.55:
		otsikko = "HYVÄ LEIMA  %d %%" % roundi(_q * 100.0)
		rivi = "Oikein päin ja tarpeeksi tumma."
	else:
		otsikko = "%s LEIMA  %d %%" % ["SUTTUINEN" if terava() < 0.5 else ("LEVINNYT" if _levia() > 0.25 else "HAALEA"), roundi(_q * 100.0)]
		rivi = "Oikein päin, mutta portsari voi epäillä."
		vari = Color(0.62, 0.4, 0.1)
	var r := Rect2(c.size.x - 424.0, 24, 400, 112)
	MG.box(c, r, KERMA, 12, 10, VIOLETTI, 4)
	MG.sign(c, Rect2(r.position + Vector2(22, 14), Vector2(356, 46)), otsikko, vari, Color.WHITE, 26)
	c.draw_string(f, r.position + Vector2(0, 92), rivi, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, INK)
	return r
