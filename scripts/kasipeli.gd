extends "res://scripts/kota_minigame.gd"
## Käsillä tehtävän pienoispelin pohja ensimmäisestä persoonasta: peli on pöydän, koneen tai muun kohteen lapsi, joten paikka, valo ja väki
## tulevat pelimaailmasta. Täällä ovat pelaajan kädet (kumpikin käsi otteesta toiseen), kameran rajaukset, lähellä olevien huutelu,
## kerronta ja muu käyttöliittymä sekä koodissa lasketut äänet. Itse peli on aliluokassa (perhonsidonta_game.gd, baarikone_game.gd).
## Koukut: _rajaukset, _kuvakulma, _huudot, _otetaulu, _otteen_sormet, _sormet, _kaden_kohde, _vasemman_kohde, _kasi_lisa, _kadet_lisa,
## _kadet_valmis, _lepo_ote, _aanitaulu, _peli, _nayta, _ohjeteksti, _tilanne, _hud_esteet ja _piirra_peli.

signal comment(text: String)
signal huuto(nimi: String, rivi: String)

const Huutelu := preload("res://scripts/huutelu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")

const FOV := 46.0

var drunk := 0.0
var isanta := {}  # {"nimi", "solmu": Node3D}: paikan isäntä tai opastaja (hahmolla kupla osoittaa suuhun)
var _isanta_puhuu := false
var kaukaa := Transform3D()  # maailman piste -> pelin maailma, kun peli on tarkalla näyttämöllä (tarkka_nayttamo.gd siirto)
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
var _rajaus := "kone"
var _silma := Vector3.ZERO
var _katsekohde := Vector3.ZERO
var _fov := FOV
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
	_set_crosshair(false)
	_omat = OmaKadet.new(self)
	_omat.siirto = Vector3(0, 0.0, -0.13)  # hartiat silmän etupuolella: käsi yltää kylkeen ja kaapin päälle
	var alku: Array = _rajaukset()[_rajaus]
	_silma = alku[0]
	_katsekohde = alku[1]
	_fov = alku[2] if alku.size() > 2 else FOV
	eye = _silma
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


## Himmeä lisävalo kohteelle ja käsille ilman varjoa (valot ovat usein katossa pelaajan takana).
func _lisavalo(pos: Vector3, teho := 0.4) -> void:
	var valo := OmniLight3D.new()
	valo.position = pos
	valo.light_color = Color(1.0, 0.9, 0.76)
	valo.light_energy = teho
	valo.light_specular = 0.0
	valo.omni_range = 1.8
	add_child(valo)


# --- Koukut aliluokalle ---------------------------------------------------------------------------------------------------

## Kameran rajaukset kohteen kehyksessä: nimi -> [silmä, katseen kohde, (näkökulma)]. Aloitus on _rajaus-nimen rajaus.
func _rajaukset() -> Dictionary:
	return {}


## Nykyinen rajaus [silmä, kohde, (näkökulma)]; asettaa _rajaus-nimen.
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


## Käden sormet juuri nyt otteessa malli (esim. painallus tai näpäytys).
func _sormet(_malli: String, o: Dictionary) -> Dictionary:
	return o.rots


## Oikean käden kohde: [avain, malli, esineen asento, kesto]; tyhjä = käsi pois.
func _kaden_kohde() -> Array:
	return []


## Vasemman käden kohde samoin.
func _vasemman_kohde() -> Array:
	return []


func _kasi_lisa() -> Vector3:
	return Vector3.ZERO


## Aliluokan omat kädet ennen asentoa: dict kuten oma_kadet.gd paivita().
func _kadet_lisa(_dict: Dictionary, _delta: float) -> void:
	pass


## Kädet ovat paikoillaan: esineet todelliseen käteen (_omat.kadessa).
func _kadet_valmis() -> void:
	pass


func _lepo_ote() -> String:
	return ""


## nimi -> [[taajuus, voimakkuus, vaimeneminen /s], ...], kohinaisku, sen vaimeneminen, pituus (s)
func _aanitaulu() -> Dictionary:
	return {}


func _peli(_delta: float) -> void:
	pass


## Kohteen osat pelin tilan mukaan.
func _nayta(_delta: float) -> void:
	pass


func _ohjeteksti() -> String:
	return ""


func _tilanne() -> String:
	return ""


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
	return Input.is_action_pressed("interact") or (Settings.hiiri_alhaalla() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _tech(id: String, text: String) -> void:
	if not id in _techs:
		_techs.append(id)
		comment.emit(text)


func _isannan_nimi() -> String:
	return str(isanta.get("nimi", ""))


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
	_fov = lerpf(_fov, r[2] if r.size() > 2 else FOV, u)
	_cam.fov = _fov


## Testille: kamera suoraan nykyiseen rajaukseen ilman liukua.
func super_kamera() -> void:
	var a := _aim_to(_katsekohde)
	_yaw = PI + wrapf(a.x - PI, -PI, PI)
	_pitch = a.y
	super._update_camera(0.0)
	_cam.fov = _fov


# --- Kädet ----------------------------------------------------------------------------------------------------------------
# Käden asento lasketaan esineen kehyksestä (ote) maailman käteen ja liu'utetaan otteesta toiseen käden kehyksessä. Esineen kehys: +X =
# sormien välisen paksuuden suunta (kolikon ja nupin siiven normaali), +Y ylös; kierto kiertää kättä X:n ympäri (haettu testillä,
# esim. pajatso_kuvat --osa=hae).

var kumarrus := 0.08  # selän kallistus eteen 0..1 (oma_kadet.gd)
const LOYSA := {"middle": [0.75, 0.6, 0.3], "ring": [0.9, 0.75, 0.35], "pinky": [0.95, 0.8, 0.4]}
const NYRKKI := {"middle": [1.1, 0.9, 0.4], "ring": [1.25, 1.1, 0.5], "pinky": [1.25, 1.15, 0.5]}
const SUORAT := {"middle": [0.3, 0.35, 0.15], "ring": [0.4, 0.45, 0.2], "pinky": [0.5, 0.5, 0.25]}

var _otteet := {}
var _ka_avain := ""  # oikean käden kohde nyt ja aika siinä
var _ka_t := 0.0
var _kn := {}  # oikea käsi nyt: {"h": Transform3D, "rots", "kyynar"}
var _liuku := {"_r": {"avain": "", "t": 0.0, "alku": {}, "nyt": {}}, "_l": {"avain": "", "t": 0.0, "alku": {}, "nyt": {}}}


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	var o: Array = _otetaulu()[malli]
	var g := Ote.pinch_fit(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3], "kallistus": o[6] if is_nan(kallistus) else kallistus})
	var rots := _otteen_sormet(malli, g.rots)
	var k := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
	var x := Basis(Vector3.BACK, PI) if (bool(o[5]) if kaanto < 0 else kaanto == 1) else Basis()
	return {"rots": rots, "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(Vector3.RIGHT, k) * x, o[1]) * Transform3D(g.obj_basis, g.center).affine_inverse()}


func _ote(malli: String, lr := "_r") -> Dictionary:
	var avain := malli if lr == "_r" else malli + lr
	if not _otteet.has(avain):
		_otteet[avain] = tee_ote(malli, NAN, -1, NAN, Vector3.ZERO, lr)
	return _otteet[avain]


## Käsi lr liukuu kohteeseensa: palauttaa paivita():n parin [ote, asento] tai tyhjän, kun käsi on poissa.
func _liu(lr: String, kohde: Array, delta: float) -> Array:
	var l: Dictionary = _liuku[lr]
	if (l.nyt as Dictionary).is_empty():
		if kohde.is_empty():
			l.avain = "pois"
			return []
		var e := _ote(_lepo_ote() if _lepo_ote() != "" else str(kohde[1]), lr)
		l.nyt = {"h": _piilokasi(lr), "rots": e.rots, "kyynar": e.kyynar}
	var avain: String = kohde[0] if not kohde.is_empty() else "pois"
	if avain != l.avain:
		l.alku = (l.nyt as Dictionary).duplicate()
		l.mista = l.avain
		l.avain = avain
		l.t = 0.0
	l.t = float(l.t) + delta
	var nyt: Dictionary = l.nyt
	var alku: Dictionary = l.alku
	if kohde.is_empty():
		var u := smoothstep(0.0, 1.0, float(l.t) / 0.35)
		nyt.h = _vali(alku.h, _piilokasi(lr), u)
		nyt.h.origin += _liukukaari(lr, l.get("mista", ""), avain, u)
		if u >= 1.0:
			return []
	else:
		var o := _ote(kohde[1], lr)
		var u := smoothstep(0.0, 1.0, float(l.t) / maxf(kohde[3], 0.01))
		var rots: Dictionary = _sormet(kohde[1], o)
		var h: Transform3D = (kohde[2] as Transform3D) * (o.kasi as Transform3D)
		if lr == "_r":
			h.origin += _kasi_lisa()
		if u >= 1.0:
			nyt = {"h": h, "rots": rots, "kyynar": o.kyynar}
		else:
			var r := {}
			for i: int in rots:
				r[i] = (alku.rots.get(i, rots[i]) as Quaternion).slerp(rots[i], u)
			nyt = {"h": _vali(alku.h, h, u), "rots": r, "kyynar": (alku.kyynar as Vector3).lerp(o.kyynar, u)}
			nyt.h.origin += _liukukaari(lr, l.get("mista", ""), avain, u)
		l.nyt = nyt
	return [{"rots": nyt.rots, "kasi": Transform3D(), "kyynar": nyt.kyynar}, nyt.h]


## Käden kiertotie siirtymässä otteesta toiseen (u 0..1): poikkeama suorasta, 0 päissä. Peli kiertää esineiden ympäri.
func _liukukaari(_lr: String, _mista: String, _mihin: String, _u: float) -> Vector3:
	return Vector3.ZERO


func _kadet(delta: float) -> void:
	var dict := {}
	var r := _liu("_r", _kaden_kohde(), delta)
	if not r.is_empty():
		dict["_r"] = r
	_ka_avain = _liuku["_r"].avain
	_ka_t = _liuku["_r"].t
	_kn = _liuku["_r"].nyt
	var v := _liu("_l", _vasemman_kohde(), delta)
	if not v.is_empty():
		dict["_l"] = v
	_kadet_lisa(dict, delta)
	_omat.paivita(kumarrus, dict)
	_kadet_valmis()


func _piilokasi(lr := "_r") -> Transform3D:
	var k := _omat.katse()
	return Transform3D(k * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), eye + k * Vector3(0.3 if lr == "_r" else -0.3, -0.55, -0.1))


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), u), a.origin.lerp(b.origin, u))


# --- Huutelu ja käyttöliittymä --------------------------------------------------------------------------------------------

func _sano(t: String, s := 3.2) -> void:
	_viesti = t
	_viesti_t = s


## Puhujan suu maailmassa: hahmolla pään luusta (istuva ja kumartuva mukaan), muulla solmulla 1,6 m sen yllä.
func _suu(h: Node3D) -> Vector3:
	if h.has_method("bone_position"):
		return h.global_transform * ((h.call("bone_position", "Head") as Vector3) + (h.call("bone_delta", "Head") as Basis) * Vector3(0, -0.045, -0.1))
	return h.global_position + Vector3(0, 1.6, 0)


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	var h := huutelijat.duplicate()
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		h.append({"nimi": isanta.nimi, "paikka": kaukaa * _suu(isanta.solmu), "mista": ""})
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
	var ennen := _huutelu.teksti
	_huutelu.huuda(laji, tod, tarkea)
	if _huutelu.teksti != ennen:
		_isanta_puhuu = isanta.has("nimi") and puhuja.nimi == isanta.nimi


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
func _nappi(k: String) -> String:
	return Settings.nappi(k, _hiiren_napit())


static func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",").trim_suffix(",00")


var _ohje_nyt := ""


func _ohje() -> void:
	var t := _ohjeteksti() if _end_t < 0.0 else ""
	if t != _ohje_nyt:
		_ohje_nyt = t
		set_help(t)
	_task.text = _tilanne() if _end_t < 0.0 else ""


## Tilanteen ja kerronnan keskikohta (px), kun laatikon leveys on w. Peli siirtää tekstit pois kohteen päältä.
func _tekstin_keski(s: Vector2, _w: float) -> float:
	return s.x / 2.0


func _piirra_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _task.text != "":
		var w := _task.get_theme_font("font").get_string_size(_task.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
		var kx := _tekstin_keski(s, w)
		_task.offset_left = (kx - s.x / 2.0) * 2.0  # leveä nimiö keskittää tekstin: siirto molempiin reunoihin
		_task.offset_right = 0.0
		MG.box(ci, Rect2(kx - w / 2.0, 9, w, 34), Color(0.08, 0.07, 0.06, 0.78), 9)
	var esteet := _hud_esteet(s)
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
		var r := Rect2(_tekstin_keski(s, w) - w / 2.0, 52, w, 40)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, r.position + Vector2(0, 27), _viesti, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(0.2, 0.14, 0.08))
		esteet.append(r)
	if _huutelu.nakyy():
		if _isanta_puhuu and is_instance_valid(isanta.get("solmu")):
			_huutelu.paikka = kaukaa * _suu(isanta.solmu)  # pää kääntyy puhuessa: nokka pysyy suussa
		_huutelu.piirra(ci, _cam, esteet, _rajaus)


# --- Äänet -----------------------------------------------------------------------------------------------------------------
# Äänet lasketaan: metallin ominaistaajuudet vaimenevina siniaaltoina ja lyhyt isku kohinana.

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


## Peliohjaimen poikkeukset (syote.gd): valinnat askeltavat, joten tatti on suuntanäppäin.
func ohjaimen_asettelu() -> Dictionary:
	return {}
