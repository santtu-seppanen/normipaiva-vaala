extends "res://scripts/kota_minigame.gd"
## Baarin pelikoneiden yhteinen pohja (pajatso_game.gd, hedelmapeli_game.gd). Peli on koneen lapsi, joten paikka, valo ja väki tulevat
## baarista. Täällä ovat pelaajan kädet (oikea käsi otteesta toiseen, vasemmalla kämmenellä markan kolikot), kameran rajaukset, lähellä
## olevien huutelu, kerronta ja muu käyttöliittymä sekä koodissa lasketut äänet. Koneen oma peli on aliluokassa.
## Koukut: _rajaukset, _kuvakulma, _huudot, _otetaulu, _otteen_sormet, _sormet, _kaden_kohde, _kasi_lisa, _kammen_esilla, _kourassa,
## _sormissa, _kolikon_koko, _lepo_ote, _aanitaulu, _peli, _nayta, _ohjeteksti, _tilanne, _hud_esteet ja _piirra_peli.

signal comment(text: String)
signal huuto(nimi: String, rivi: String)

const Raha := preload("res://scripts/pajatso_kone.gd")  # markan kolikko
const Kasa := preload("res://scripts/kolikkokasa_3d.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")

const VITONEN := 5.0  # vaihtokoneen kolikko
const FOV := 46.0

var kone: Dictionary  # koneen rakenna(): solmu ja liikkuvat osat
var money := 10.0
var coins := -1  # markan kolikot (kämmen ja kouru; osa rahoista); -1 = alussa rahoista
var drunk := 0.0
var isanta := {}  # {"nimi", "solmu": Node3D}
var huutelijat: Array = []  # lähellä olevat (main.gd _lahella_olevat)
var testi_alas := -1  # testi: E pohjassa (1), ylhäällä (0), -1 = oikea näppäin

var _end_t := -1.0
var _techs: Array = []
var _pop_teksti := ""
var _pop_t := 0.0
var _pop_p := Vector3.ZERO
var _pop_vari := Color.WHITE
var _pop_koko := 40
var _viesti := ""
var _viesti_t := 0.0
var _sparks: Array = []
var _huutelu := Huutelu.new()
var _hud_c: Control
var _kadessa_k: MeshInstance3D  # oikean käden kolikko
var _kammen: Kasa
var _rajaus := "kone"
var _silma := Vector3.ZERO
var _katsekohde := Vector3.ZERO
var _vapaa := Vector2.ZERO  # hiirellä katsominen
var _vapaa_t := 0.0
var _aanet := {}


func _init() -> void:
	tuuli = false
	huojunta = 0.3
	mouse_aims = false
	yaw_center = PI


func _start() -> void:
	huojunta += drunk * 0.6
	if coins < 0:
		coins = int(money) % int(VITONEN)  # taskun pikkuraha: loput ovat vitosia ja seteleitä
	_set_crosshair(false)
	_omat = OmaKadet.new(self)
	_omat.siirto = Vector3(0, 0.0, -0.13)  # hartiat silmän etupuolella: käsi yltää kylkeen ja kaapin päälle
	_silma = _rajaukset().kone[0]
	_katsekohde = _rajaukset().kone[1]
	eye = _silma
	_kadessa_k = _uusi_kolikko(true)
	_kammen = _uusi_kasa(Rect2(-0.018, -0.03, 0.05, 0.05), 0.0125, 24)  # kämmenen pinta: pajatso_kuvat --osa=hae --ote=kammen
	for k: String in _aanitaulu():
		_aanet[k] = _aani(k)
	_task.add_theme_font_size_override("font_size", 22)
	_task.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_task.offset_top = 10
	_task.offset_bottom = 42
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.draw.connect(_piirra_hud)
	_layer.add_child(_hud_c)
	_layer.move_child(_hud_c, 0)
	comment.connect(func(t: String) -> void: _sano(t))
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: huuto.emit(nimi, rivi))


## Baarin valot ovat katossa pelaajan takana: himmeä lisävalo koneelle ja käsille ilman varjoa.
func _lisavalo(pos: Vector3, teho := 0.4) -> void:
	var valo := OmniLight3D.new()
	valo.position = pos
	valo.light_color = Color(1.0, 0.9, 0.76)
	valo.light_energy = teho
	valo.light_specular = 0.0
	valo.omni_range = 1.8
	add_child(valo)


# --- Koukut aliluokalle ---------------------------------------------------------------------------------------------------

## Kameran rajaukset koneen kehyksessä: nimi -> [silmä, katseen kohde]. "kone" on perusrajaus.
func _rajaukset() -> Dictionary:
	return {}


## Nykyinen rajaus [silmä, kohde]; asettaa _rajaus-nimen.
func _kuvakulma() -> Array:
	return _rajaukset()[_rajaus]


## Tilanne -> [[puhuja (pieni nimi, "isäntä" tai "" = kuka tahansa), repliikki], ...].
func _huudot() -> Dictionary:
	return {}


## malli -> [säde, kohta esineessä, etusormen koukistus, muut sormet, kierto (1/24 kierrosta), kääntö X:n suunnassa, kallistus, kyynärpää]
func _otetaulu() -> Dictionary:
	return {}


func _otteen_sormet(_malli: String, rots: Dictionary) -> Dictionary:
	return rots


## Oikean käden sormet juuri nyt otteessa malli (esim. painallus tai näpäytys).
func _sormet(_malli: String, o: Dictionary) -> Dictionary:
	return o.rots


## Oikean käden kohde: [avain, malli, esineen asento, kesto]; tyhjä = käsi pois.
func _kaden_kohde() -> Array:
	return []


func _kasi_lisa() -> Vector3:
	return Vector3.ZERO


func _kammen_esilla() -> bool:
	return false


func _kourassa() -> int:
	return coins


## Kolikon ote, jos oikean käden sormissa on nyt kolikko, muuten "".
func _sormissa(_avain: String) -> String:
	return ""


func _kolikon_koko() -> float:
	return 1.0


## Kolikon siirto sormien välissä koneen kehyksessä (rakoon luistava kolikko).
func _kolikon_luisto() -> Vector3:
	return Vector3.ZERO


func _lepo_ote() -> String:
	return "kolikko"


## nimi -> [[taajuus, voimakkuus, vaimeneminen /s], ...], kohinaisku, sen vaimeneminen, pituus (s)
func _aanitaulu() -> Dictionary:
	return {}


func _peli(_delta: float) -> void:
	pass


## Koneen osat ja kolikot pelin tilan mukaan.
func _nayta(_delta: float) -> void:
	pass


func _ohjeteksti() -> String:
	return ""


func _tilanne() -> String:
	return "Rahaa %s mk   ·   markan kolikoita %d" % [_eur(money), coins]


## Ruudun alueet, joita puhekupla ei saa peittää.
func _hud_esteet(s: Vector2) -> Array:
	return [Rect2(s.x * 0.22, 120, s.x * 0.56, s.y - 230)]


## Pelin omat merkit ruudulle; lisää esteet-listaan niiden alueet.
func _piirra_peli(_ci: Control, _s: Vector2, _f: Font, _vaalea: Color, _esteet: Array) -> void:
	pass


# --- Perusaskel -------------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_viesti_t = maxf(0.0, _viesti_t - delta)
	_pop_t = maxf(0.0, _pop_t - delta)
	_huutelu.askel(delta)
	MG.sparks_step(_sparks, delta)
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t < 0.0:
			_quit()
			return
	_peli(delta)
	if _done:
		return
	_nayta(delta)
	_kadet(delta)
	_ohje()
	_hud_c.queue_redraw()


func _finish() -> void:
	_quit()


func _can_quit() -> bool:
	return _end_t < 0.0


func _mouse_moved(rel: Vector2) -> void:
	_vapaa = Vector2(clampf(_vapaa.x - rel.x, -0.5, 1.5), clampf(_vapaa.y - rel.y, -0.45, 0.35))
	_vapaa_t = 1.2


func _painettu() -> bool:
	if testi_alas >= 0:
		return testi_alas == 1
	return Input.is_action_pressed("interact") or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _tech(id: String, text: String) -> void:
	if not id in _techs:
		_techs.append(id)
		comment.emit(text)


func _isannan_nimi() -> String:
	return str(isanta.get("nimi", "Isäntä"))


func _uusi_kolikko(tarkka: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Raha.kolikko(tarkka)
	m.visible = false
	add_child(m)
	return m


func _uusi_kasa(a: Rect2, y: float, enint: int) -> Kasa:
	var k := Kasa.new()
	add_child(k)
	k.aseta(a, y, Raha.kolikko(true), Raha.KOLIKKO_R, Raha.KOLIKKO_T, enint)
	return k


# --- Kamera ---------------------------------------------------------------------------------------------------------------

func _update_camera(delta: float) -> void:
	var r := _kuvakulma()
	var u := 1.0 - exp(-5.0 * delta)
	_silma = _silma.lerp(r[0], u)
	_katsekohde = _katsekohde.lerp(r[1], u)
	eye = _silma
	var a := _aim_to(_katsekohde)
	_vapaa_t -= delta
	if _vapaa_t <= 0.0:
		_vapaa *= exp(-3.0 * delta)
	if _end_t >= 0.0:  # pää kääntyy isäntään päin: kulma liukuu, ei katseen kohde (kohde voi kulkea silmän läpi)
		a = _aim_to(r[1])
		_yaw = lerp_angle(_yaw, a.x, u)
		_pitch = lerpf(_pitch, a.y, u)
	else:
		_yaw = PI + wrapf(a.x - PI, -PI, PI) + _vapaa.x
		_pitch = a.y + _vapaa.y
	super(delta)
	_cam.fov = FOV


## Testille: kamera suoraan nykyiseen rajaukseen ilman liukua.
func super_kamera() -> void:
	var a := _aim_to(_katsekohde)
	_yaw = PI + wrapf(a.x - PI, -PI, PI)
	_pitch = a.y
	super._update_camera(0.0)
	_cam.fov = FOV


# --- Kädet ----------------------------------------------------------------------------------------------------------------
# Käden asento lasketaan esineen kehyksestä (ote) maailman käteen ja liu'utetaan otteesta toiseen käden kehyksessä. Esineen kehys: +X =
# sormien välisen paksuuden suunta (kolikon ja nupin siiven normaali), +Y ylös; kierto kiertää kättä X:n ympäri (haettu:
# pajatso_kuvat --osa=hae).

const LOYSA := {"middle": [0.75, 0.6, 0.3], "ring": [0.9, 0.75, 0.35], "pinky": [0.95, 0.8, 0.4]}
const NYRKKI := {"middle": [1.1, 0.9, 0.4], "ring": [1.25, 1.1, 0.5], "pinky": [1.25, 1.15, 0.5]}
const SUORAT := {"middle": [0.3, 0.35, 0.15], "ring": [0.4, 0.45, 0.2], "pinky": [0.5, 0.5, 0.25]}
var kammen_kierto := 0.8  # vasemman kämmenen sormien suunta (rad, katseesta oikealle)
var kammen_paikka := Vector3(-0.2, -0.2, -0.42)  # katseen kehyksessä
var kammen_kyynar := Vector3(0.1, -1.0, 0.1)

var _otteet := {}
var _ka_avain := ""
var _ka_t := 0.0
var _ka_alku := {}
var _kn := {}  # oikea käsi nyt: {"h": Transform3D, "rots", "kyynar", "esilla"}
var _vasen := 0.0  # vasen käsi esillä 0..1


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO) -> Dictionary:
	var o: Array = _otetaulu()[malli]
	var g := Ote.pinch_fit(_omat.hahmo, "_r", o[0], {"etu": o[2], "muut": o[3], "kallistus": o[6] if is_nan(kallistus) else kallistus})
	var rots := _otteen_sormet(malli, g.rots)
	var k := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
	var x := Basis(Vector3.BACK, PI) if (bool(o[5]) if kaanto < 0 else kaanto == 1) else Basis()
	return {"rots": rots, "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(Vector3.RIGHT, k) * x, o[1]) * Transform3D(g.obj_basis, g.center).affine_inverse()}


func _ote(malli: String) -> Dictionary:
	if not _otteet.has(malli):
		_otteet[malli] = tee_ote(malli)
	return _otteet[malli]


## Vasen kämmen ylöspäin kolikot kourassa: ruudun vasemmassa alakulmassa koneen vieressä.
func _kammen_tf() -> Transform3D:
	var u := smoothstep(0.0, 1.0, _vasen)
	var k := _omat.katse()
	var s: Array = _kammen_siirto()
	return Transform3D(k * Basis(Vector3.UP, -kammen_kierto - float(s[1])), eye + k * (kammen_paikka + (s[0] as Vector3) + Vector3(-0.05, -0.24, 0.1) * (1.0 - u)))


## Kämmenen siirto (katseen kehyksessä) ja kierto (rad), kun oikea käsi noukkii siitä kolikon.
func _kammen_siirto() -> Array:
	return [Vector3.ZERO, 0.0]


## Vasemman käden ote: kämmenen pinnan kehys (+Y kämmenestä ylös, -Z sormien suunta).
func _kammenote() -> Dictionary:
	if not _otteet.has("kammen"):
		var g := Ote.pinch(_omat.hahmo, "_l", 0.02, {"etu": [0.32, 0.3, 0.15], "muut": {"middle": [0.36, 0.34, 0.15], "ring": [0.42, 0.36, 0.18], "pinky": [0.48, 0.4, 0.2]}})
		var fr := Ote.hand_frame(_omat.hahmo.skeleton, "_l")
		var n: Vector3 = fr.n
		var f: Vector3 = fr.f
		var s: float = g.scale
		var tf := Transform3D(Basis(n.cross(-f) / s, n / s, -f / s), f * float(fr.len) * 0.72 + n * (0.0155 / s))
		_otteet["kammen"] = {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.25), "kyynar": kammen_kyynar, "kasi": tf.affine_inverse()}
	return _otteet["kammen"]


func _kadet(delta: float) -> void:
	var dict := {}
	var kohde := _kaden_kohde()
	if _kn.is_empty():
		_kn = {"h": _piilokasi(), "rots": _ote(_lepo_ote()).rots, "kyynar": _ote(_lepo_ote()).kyynar}
	var avain: String = kohde[0] if not kohde.is_empty() else "pois"
	if avain != _ka_avain:
		_ka_alku = _kn.duplicate()
		_ka_avain = avain
		_ka_t = 0.0
	_ka_t += delta
	if kohde.is_empty():
		var u := smoothstep(0.0, 1.0, _ka_t / 0.35)
		_kn.h = _vali(_ka_alku.h, _piilokasi(), u)
		if u < 1.0:
			dict["_r"] = [{"rots": _kn.rots, "kasi": Transform3D(), "kyynar": _kn.kyynar}, _kn.h]
	else:
		var o := _ote(kohde[1])
		var u := smoothstep(0.0, 1.0, _ka_t / maxf(kohde[3], 0.01))
		var rots: Dictionary = _sormet(kohde[1], o)
		var h: Transform3D = (kohde[2] as Transform3D) * (o.kasi as Transform3D)
		h.origin += _kasi_lisa()
		if u >= 1.0:
			_kn = {"h": h, "rots": rots, "kyynar": o.kyynar}
		else:
			var r := {}
			for i: int in rots:
				r[i] = (_ka_alku.rots.get(i, rots[i]) as Quaternion).slerp(rots[i], u)
			_kn = {"h": _vali(_ka_alku.h, h, u), "rots": r, "kyynar": (_ka_alku.kyynar as Vector3).lerp(o.kyynar, u)}
		dict["_r"] = [{"rots": _kn.rots, "kasi": Transform3D(), "kyynar": _kn.kyynar}, _kn.h]
	_vasen = move_toward(_vasen, 1.0 if _kammen_esilla() else 0.0, delta * 4.0)
	var kour := clampi(_kourassa(), 0, 20)
	_kammen.visible = _vasen > 0.02
	if _vasen > 0.02:
		var tf := _kammen_tf()
		dict["_l"] = [_kammenote(), tf]
		_kammen.transform = tf
		if _kammen.lepo() != kour:
			_kammen.tayta(kour)
	_omat.paivita(0.08, dict)
	# Kolikko oikean käden sormissa: seuraa todellista kättä.
	var malli := _sormissa(avain)
	_kadessa_k.visible = malli != ""
	if malli != "":
		var e: Transform3D = _omat.kadessa("_r") * (_ote(malli).kasi as Transform3D).affine_inverse()
		_kadessa_k.transform = Transform3D(e.basis.orthonormalized() * Basis(Vector3.BACK, -PI / 2.0), e.origin).scaled_local(Vector3.ONE * _kolikon_koko())
		_kadessa_k.position += _kolikon_luisto()


func _piilokasi() -> Transform3D:
	var k := _omat.katse()
	return Transform3D(k * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), eye + k * Vector3(0.3, -0.55, -0.1))


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), u), a.origin.lerp(b.origin, u))


# --- Huutelu ja käyttöliittymä --------------------------------------------------------------------------------------------

func _sano(t: String, s := 3.2) -> void:
	_viesti = t
	_viesti_t = s


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	var h := huutelijat.duplicate()
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		h.append({"nimi": isanta.nimi, "paikka": (isanta.solmu as Node3D).global_position + Vector3(0, 1.6, 0), "mista": ""})
	# Isäntä sanoo vain omat repliikkinsä, muut yhteisiä ja omiaan. Puhuja valitaan tässä, jotta tyhjiä vuoroja ei tule.
	var rivit := {}
	for x: Dictionary in h:
		var nimi := str(x.nimi).to_lower()
		var on_isanta: bool = isanta.has("nimi") and x.nimi == isanta.nimi
		if vain_isanta and not on_isanta:
			continue
		var omat: Array = (_huudot()[laji] as Array).filter(func(l: Array) -> bool: return l[0] == nimi or (on_isanta and l[0] == "isäntä") or (l[0] == "" and not on_isanta))
		if not omat.is_empty():
			rivit[x] = omat.map(func(l: Array) -> Array: return ["", l[1]])
	if rivit.is_empty():
		return
	var puhuja: Dictionary = rivit.keys().pick_random()
	_huutelu.huutelijat = [puhuja]
	_huutelu.rivit = {laji: rivit[puhuja]}
	if tarkea:
		_huutelu.ika = maxf(_huutelu.ika, 5.0)
	_huutelu.huuda(laji, tod, tarkea)


func _pop(t: String, p: Vector3, c: Color, koko := 40) -> void:
	_pop_teksti = t
	_pop_t = 1.6
	_pop_p = p
	_pop_vari = c
	_pop_koko = koko


func _kipinoi(p: Vector3, n: int) -> void:
	MG.sparks_burst(_sparks, _ruudulla(p), Color(1.0, 0.8, 0.3), n)


func _ruudulla(p: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(p))


## Näppäin kerrontaan ilman ohjepalkin hakasulkeita.
static func _nappi(k: String) -> String:
	return Settings.cap(k).trim_prefix("[").trim_suffix("]")


static func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",").trim_suffix(",00")


var _ohje_nyt := ""


func _ohje() -> void:
	var t := _ohjeteksti() if _end_t < 0.0 else ""
	if t != _ohje_nyt:
		_ohje_nyt = t
		set_help(t)
	_task.text = _tilanne() if _end_t < 0.0 else ""


func _piirra_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _task.text != "":
		var w := _task.get_theme_font("font").get_string_size(_task.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
		MG.box(ci, Rect2(s.x / 2.0 - w / 2.0, 9, w, 34), Color(0.08, 0.07, 0.06, 0.78), 9)
	var esteet := _hud_esteet(s)
	if _vasen > 0.4:
		esteet.append(Huutelu.este(_cam, [to_global(_kammen_tf().origin)], 90.0, s))
	_piirra_peli(ci, s, f, vaalea, esteet)
	MG.sparks_draw(ci, _sparks)
	if _pop_t > 0.0:
		var q := _ruudulla(_pop_p) + Vector2(0, -18.0 * (1.6 - _pop_t))
		q.y = clampf(q.y, 150.0, s.y - 130.0)  # kerronnan ja ohjepalkin väliin
		var al := clampf(_pop_t / 0.4, 0.0, 1.0)
		ci.draw_string_outline(f, q - Vector2(200, 0), _pop_teksti, HORIZONTAL_ALIGNMENT_CENTER, 400, _pop_koko, 10, Color(0.12, 0.05, 0.0, al))
		ci.draw_string(f, q - Vector2(200, 0), _pop_teksti, HORIZONTAL_ALIGNMENT_CENTER, 400, _pop_koko, Color(_pop_vari, al))
	if _viesti_t > 0.0:
		var w := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 40.0
		var r := Rect2(s.x / 2.0 - w / 2.0, 52, w, 40)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, r.position + Vector2(0, 27), _viesti, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(0.2, 0.14, 0.08))
		esteet.append(r)
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, esteet, _rajaus)


# --- Äänet -----------------------------------------------------------------------------------------------------------------
# Kolikon ja koneen äänet lasketaan: metallin ominaistaajuudet vaimenevina siniaaltoina ja lyhyt isku kohinana.

static var _aanivarasto := {}


func _aani(k: String) -> AudioStreamPlayer:
	var avain := (get_script() as Script).resource_path + k  # varasto on yhteinen kaikille koneille
	if not _aanivarasto.has(avain):
		_aanivarasto[avain] = _laske_aani(_aanitaulu()[k])
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = _aanivarasto[avain]
	p.max_polyphony = 6
	add_child(p)
	return p


func _soi(k: String, db: float, korkeus := 1.0) -> void:
	var p: AudioStreamPlayer = _aanet[k]
	p.volume_db = db
	p.pitch_scale = korkeus
	p.play()


static func _laske_aani(a: Array) -> AudioStreamWAV:
	var rate := 32000
	var n := int(rate * float(a[3]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var data := PackedByteArray()
	data.resize(n * 2)
	var ed := 0.0
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for m: Array in a[0]:
			v += float(m[1]) * sin(TAU * float(m[0]) * t) * exp(-float(m[2]) * t)
		ed = lerpf(ed, rng.randf_range(-1.0, 1.0), 0.6)
		v += ed * float(a[1]) * exp(-float(a[2]) * t)
		v *= minf(1.0, t * 3000.0) * clampf((n - i) / 200.0, 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v * 0.6, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
