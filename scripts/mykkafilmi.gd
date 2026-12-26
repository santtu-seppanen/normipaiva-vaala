extends Node
## Mykkäelokuva "Kylän kesä" Vaalan elokuvapäivien kankaalle (veturitalli_sali.gd, vaala_esitys.gd): neljä 3D-kohtausta omassa maailmassaan
## (SubViewport) ja välitekstit. Kuva piirretään 18 kertaa sekunnissa kuten mykkäfilmi pyöri, ja valkokangas.gdshader tekee siitä mustavalkoisen
## ja naarmuisen. Elokuva on keksitty: tapahtumat ja henkilöt eivät ole Valentin Vaalan elokuvista. Esikuvina 1930-luvun kylänraitit ja
## tanssilavat Finnan kuvista (docs/tekijanoikeudet.md).
## Kaikki asennot lasketaan filmin ajasta (aika), joten testi voi hypätä mihin kohtaan tahansa (hyppaa).

signal valmistui

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Hevonen := preload("res://scripts/hevonen.gd")
const Soutuvene := preload("res://scripts/soutuvene.gd")
const Esineet := preload("res://scripts/retki_esineet.gd")
const Maasto := preload("res://scripts/retki_maasto.gd")
const Forest := preload("res://scripts/forest.gd")
const Osat := preload("res://scripts/elokuvasali.gd")
const Hame := preload("res://scripts/hame.gd")
const KOIRA := preload("res://assets/animals/ShibaInu.glb")

const KOKO := Vector2i(640, 480)
const FPS := 18.0
const KOHTAUS_S := 22.0
const KORTTI_S := 4.6
const ALKU_S := 7.0
const LOPPU_S := 5.0
## Kohtaus -> [levyn laji, väliteksti]
const KOHTAUKSET := {
	"raitti": ["jenkka", "Kylän raitilla\noli vilskettä."],
	"varas": ["polkka", "Vaan kuka vei\nkauppiaan makkarat?"],
	"lava": ["valssi", "Lauantaina\ntanssittiin lavalla."],
	"soutu": ["hidas", "Ja sitten tuli kesäyö,\nkuten aina ennenkin."],
}
const HARMAA := Color(0.42, 0.37, 0.31)
const VALK := Color(0.90, 0.88, 0.82)
const VAKI := {
	"eino": {"hair": "Hair_SimpleParted", "hair_color": Color(0.16, 0.11, 0.08), "mpfb_shirt": "long", "shirt": Color(0.92, 0.91, 0.87), "pants": Color(0.13, 0.12, 0.12), "mpfb_pants": "long", "stripes": false, "height": 1.80},
	"aino": {"model": "female", "hair": "Hair_Long", "kampaus": "permis", "hair_color": Color(0.62, 0.47, 0.28), "mpfb_shirt": "long", "shirt": Color(0.90, 0.89, 0.85), "skirt": Color(0.50, 0.49, 0.48), "pants": Color(0.40, 0.39, 0.38), "skirt_long": true, "height": 1.66},
	"kauppias": {"hair": "Hair_SimpleParted", "hair_color": Color(0.20, 0.15, 0.11), "mpfb_shirt": "long", "shirt": Color(0.86, 0.85, 0.81), "pants": Color(0.16, 0.15, 0.14), "mpfb_pants": "long", "stripes": false, "height": 1.70, "belly": 0.9, "parta": "viikset"},
	"konstaapeli": {"hair": "Hair_Buzzed", "hair_color": Color(0.14, 0.10, 0.08), "mpfb_shirt": "long", "shirt": Color(0.07, 0.08, 0.11), "pants": Color(0.07, 0.08, 0.11), "mpfb_pants": "long", "stripes": false, "height": 1.88, "parta": "viikset"},
	"emanta": {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.58, 0.55, 0.51), "mpfb_shirt": "long", "shirt": Color(0.24, 0.22, 0.25), "skirt": Color(0.16, 0.15, 0.17), "pants": Color(0.13, 0.12, 0.14), "skirt_long": true, "height": 1.62, "belly": 0.7},
	"ukko": {"iakas": true, "hair": "Hair_SimpleParted", "hair_color": Color(0.72, 0.70, 0.66), "mpfb_shirt": "long", "shirt": Color(0.30, 0.27, 0.24), "pants": Color(0.20, 0.18, 0.16), "mpfb_pants": "long", "stripes": false, "height": 1.74},
	"poika": {"hair": "Hair_SimpleParted", "hair_color": Color(0.66, 0.52, 0.33), "mpfb_shirt": "long", "shirt": Color(0.55, 0.53, 0.49), "pants": Color(0.28, 0.26, 0.24), "mpfb_pants": "long", "stripes": false, "height": 1.76},
	"tytto": {"model": "female", "hair": "Hair_Buns", "hair_color": Color(0.24, 0.16, 0.11), "mpfb_shirt": "long", "shirt": Color(0.88, 0.87, 0.83), "skirt": Color(0.24, 0.22, 0.23), "pants": Color(0.20, 0.18, 0.19), "skirt_long": true, "height": 1.64},
}

var vp: SubViewport
var valmis := false
var aika := 0.0
var ruutu := 0
var jarjestys: Array = ["raitti", "varas", "lava", "soutu"]
var osat: Array = []  # [{"tyyppi": "alku"|"kortti"|"kohtaus"|"loppu", "id", "alku", "kesto"}]
var kesto := 0.0

var _maailma: Node3D
var _cam: Camera3D
var _env: Environment
var _aurinko: DirectionalLight3D
var _taivas: ProceduralSkyMaterial
var _kortti: Control
var _lavasteet := {}  # id -> Node3D
var _h := {}  # hahmot
var _koira: Node3D
var _koira_anim: AnimationPlayer
var _kaulin: Node3D
var _rattaat: Node3D
var _hevonen := {}
var _pyorat: Array = []
var _hanuri := {}
var _vene: Node3D
var _airot: Array[Node3D] = []
var _makkarat: Array[Node3D] = []
var _esilla := ""
var _seur := 0.0
var _hengissa := false  # näytetäänkö filmiä


func _init() -> void:
	_laske_osat()


func _laske_osat() -> void:
	osat = [{"tyyppi": "alku", "id": "", "kesto": ALKU_S}]
	for id: String in jarjestys:
		osat.append({"tyyppi": "kortti", "id": id, "kesto": KORTTI_S})
		osat.append({"tyyppi": "kohtaus", "id": id, "kesto": KOHTAUS_S})
	osat.append({"tyyppi": "loppu", "id": "", "kesto": LOPPU_S})
	kesto = 0.0
	for o: Dictionary in osat:
		o["alku"] = kesto
		kesto += float(o.kesto)


## Kohtausten järjestys päivän mukaan: soutu on aina viimeinen.
func aseta_paiva(paiva: int) -> void:
	jarjestys = [["raitti", "varas", "lava", "soutu"], ["lava", "raitti", "varas", "soutu"], ["raitti", "lava", "varas", "soutu"]][posmod(paiva, 3)]
	_laske_osat()


## Rakentaa filmin maailman pala kerrallaan (yksi pala ruutua kohden) ja piirtää joka kohtauksen kerran, jotta varjostimet kääntyvät ennen esitystä.
func rakenna() -> void:
	vp = SubViewport.new()
	vp.size = KOKO
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 1024
	add_child(vp)
	_maailma = Node3D.new()
	vp.add_child(_maailma)
	_tee_valo()
	_cam = Camera3D.new()
	_cam.near = 0.08
	_cam.far = 400.0
	_maailma.add_child(_cam)
	_cam.current = true
	_kortti = Control.new()
	_kortti.size = Vector2(KOKO)
	_kortti.draw.connect(_piirra_kortti)
	vp.add_child(_kortti)
	var askeleet: Array[Callable] = [_raitti_maasto, _raitti_talot, _raitti_pienet, _varas_maasto, _varas_kalusteet, _lava_maasto, _lava_rakenteet, _soutu_maasto, _soutu_vene, _hevosen_teko, _koiran_teko]
	for n: String in VAKI:
		askeleet.append(_hahmo.bind(n))
	askeleet.append(_hanurin_teko)
	for a: Callable in askeleet:
		await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		a.call()
		if OS.get_environment("SALIAIKA") != "":
			print("KG filmi %-34s %.0f ms" % [a, (Time.get_ticks_usec() - t0) / 1000.0])
	for i in 3:
		await get_tree().process_frame
	for id: String in KOHTAUKSET:
		for u: float in [0.2, 0.8]:
			_nayta_kohtaus(id, u * KOHTAUS_S, 1.0 / FPS)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
	_esille("")
	valmis = true
	valmistui.emit()


func _tee_valo() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var t := Sky.new()
	_taivas = ProceduralSkyMaterial.new()
	t.sky_material = _taivas
	_env.sky = t
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.86, 0.88, 0.92)
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = _env
	_maailma.add_child(we)
	_aurinko = DirectionalLight3D.new()
	_aurinko.shadow_enabled = true
	_aurinko.directional_shadow_max_distance = 45.0
	_aurinko.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_maailma.add_child(_aurinko)


## korkeus ja suunta asteina (0 = aurinko kameran takana +Z:ssa), taivas ylhäällä ja horisontissa
func _saa(korkeus: float, suunta: float, teho: float, hamara: float, yla: Color, horisontti: Color) -> void:
	_aurinko.rotation_degrees = Vector3(-korkeus, suunta, 0)
	_aurinko.light_energy = teho
	_env.ambient_light_energy = hamara
	_taivas.sky_top_color = yla
	_taivas.sky_horizon_color = horisontti
	_taivas.ground_horizon_color = horisontti.darkened(0.2)
	_taivas.ground_bottom_color = horisontti.darkened(0.6)


# --- Esitys -------------------------------------------------------------------------------------------------------------------------------------

func osa(t := -1.0) -> Dictionary:
	var x := aika if t < 0.0 else t
	for i in range(osat.size() - 1, -1, -1):
		if x >= float(osat[i].alku):
			return osat[i]
	return osat[0]


## Levyn laji, joka sopii nyt kankaalla olevaan (tai väliteksin lupaamaan) kohtaukseen; "" alussa ja lopussa.
func laji() -> String:
	var o := osa()
	return KOHTAUKSET[o.id][0] if o.id != "" else ""


func kirkkaus() -> float:
	var o := osa()
	if o.tyyppi != "kohtaus":
		return 0.13
	return {"raitti": 0.52, "varas": 0.60, "lava": 0.46, "soutu": 0.42}[o.id]


func loppui() -> bool:
	return aika >= kesto


## Filmi eteenpäin; piirtää uuden kuvan filmin tahdissa.
func aja(delta: float) -> void:
	if not valmis:
		return
	aika = minf(aika + delta, kesto)
	_seur -= delta
	if _seur <= 0.0:
		_seur = maxf(_seur + 1.0 / FPS, 0.0)
		ruutu += 1
		paivita()


func hyppaa(t: float) -> void:
	aika = t
	paivita()


func paivita() -> void:
	var o := osa()
	if o.tyyppi == "kohtaus":
		_nayta_kohtaus(o.id, aika - float(o.alku), 1.0 / FPS)
	else:
		_esille("")
		_kortti.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _nayta_kohtaus(id: String, t: float, _dt: float) -> void:
	_esille(id)
	match id:
		"raitti":
			_raitti(t)
		"varas":
			_varas(t)
		"lava":
			_lava(t)
		"soutu":
			_soutu(t)


## Kohtauksen lavaste näkyviin ja sen näyttelijät paikalle, muut pois.
const MUKANA := {
	"raitti": ["eino", "aino", "kauppias", "ukko", "emanta", "tytto"],
	"varas": ["kauppias", "konstaapeli", "emanta"],
	"lava": ["eino", "aino", "poika", "tytto", "konstaapeli", "emanta", "ukko", "kauppias"],
	"soutu": ["eino", "aino"],
}


func _esille(id: String) -> void:
	_kortti.visible = id == ""
	if id == _esilla:
		return
	_esilla = id
	for k: String in _lavasteet:
		(_lavasteet[k] as Node3D).visible = k == id
		(_lavasteet[k] as Node3D).process_mode = Node.PROCESS_MODE_INHERIT if k == id else Node.PROCESS_MODE_DISABLED
	_aurinko.visible = id != ""
	for n: String in _h:
		var ch: Node3D = _h[n]
		var on: bool = id != "" and n in MUKANA[id]
		ch.visible = on
		ch.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if on:
			if ch.get_parent() != _maailma:
				ch.reparent(_maailma, false)
			if ch.has_meta("soutaja"):
				Soutuvene.irrota(ch)
			if ch.has_meta("istuu"):
				ch.remove_meta("istuu")
			ch.clear_ik()
			ch.clear_overrides()
			ch.position = Vector3(0, -5, 0)
	if _koira != null:
		_koira.visible = id in ["raitti", "varas", "lava"]
	for m in _makkarat:
		m.visible = id == "varas"
	if _kaulin != null:
		_kaulin.visible = id == "varas"
	if not _hanuri.is_empty():
		(_hanuri.acc as Node3D).visible = id == "lava"


# --- Välitekstit --------------------------------------------------------------------------------------------------------------------------------------

func _piirra_kortti() -> void:
	var c := _kortti
	var w := float(KOKO.x)
	var h := float(KOKO.y)
	c.draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.034, 0.032))
	var v := Color(0.93, 0.91, 0.85)
	c.draw_rect(Rect2(34, 34, w - 68, h - 68), v, false, 3.0)
	c.draw_rect(Rect2(43, 43, w - 86, h - 86), v, false, 1.0)
	for sx: float in [0.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			_koriste(Vector2(43 + sx * (w - 86), 43 + sy * (h - 86)), Vector2(1.0 - 2.0 * sx, 1.0 - 2.0 * sy), v)
	var o := osa()
	var f := Kyltit.fontti("antiikva")
	var rivit: Array = []  # [teksti, koko]
	match o.tyyppi:
		"alku":
			if aika < ALKU_S * 0.5:
				rivit = [["Valentin Vaala", 46], ["-elokuvapäivät", 34], ["esittää", 24]]
			else:
				rivit = [["KYLÄN KESÄ", 60], ["mykkäelokuva", 26], ["neljässä kohtauksessa", 26]]
		"kortti":
			for r in (KOHTAUKSET[o.id][1] as String).split("\n"):
				rivit.append([r, 42])
		"loppu":
			rivit = [["LOPPU", 84]]
	var yht := 0.0
	for r: Array in rivit:
		yht += float(r[1]) * 1.38
	var y := h / 2.0 - yht / 2.0
	for r: Array in rivit:
		var k: int = r[1]
		y += k * 1.38
		var lev := f.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, k).x
		c.draw_string(f, Vector2((w - lev) / 2.0, y - k * 0.36), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, k, v)
	c.draw_line(Vector2(w / 2.0 - 70, h - 82), Vector2(w / 2.0 + 70, h - 82), v, 1.5, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0 - 9, h - 82), Vector2(w / 2.0, h - 89), Vector2(w / 2.0 + 9, h - 82), Vector2(w / 2.0, h - 75)]), v)


## Kulman köynnös: kaksi kierukkaa ja lehdet.
func _koriste(p: Vector2, s: Vector2, v: Color) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		for i in 26:
			var u := i / 25.0
			var r := 26.0 * (1.0 - 0.80 * u)
			var a := -PI / 2.0 + u * 4.3
			var q := Vector2(30.0 + cos(a) * r, 12.0 + 26.0 * 0.5 + sin(a) * r * 0.62 + 6.0)
			if k == 1:
				q = Vector2(q.y, q.x)
			pts.append(p + q * s)
		_kortti.draw_polyline(pts, v, 2.0, true)
	for q: Vector2 in [Vector2(66, 12), Vector2(12, 66), Vector2(24, 24)]:
		var a := p + q * s
		_kortti.draw_circle(a, 3.4, v, true, -1.0, true)


# --- Rakennuspalat ------------------------------------------------------------------------------------------------------------------------------------

func _juuri(id: String) -> Node3D:
	if not _lavasteet.has(id):
		var n := Node3D.new()
		n.name = id
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		_maailma.add_child(n)
		_lavasteet[id] = n
	return _lavasteet[id]


## Ruutuikkuna seinään eräksi: p = keskikohta seinän pinnalla, etu = seinän normaali.
static func _ikkuna(e: S.Era, p: Vector3, etu: Vector3, w := 0.95, h := 1.25) -> void:
	var b := Basis(Vector3.UP, atan2(etu.x, etu.z))
	var rot := Vector3(0, rad_to_deg(atan2(etu.x, etu.z)), 0)
	e.laatikko(Vector3(w, h, 0.03), p + b * Vector3(0, 0, 0.012), Color(0.075, 0.08, 0.09), rot)
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.10, h + 0.20, 0.05), p + b * Vector3(s * (w / 2.0 + 0.05), 0, 0.03), VALK, rot)
		e.laatikko(Vector3(w + 0.26, 0.10, 0.06), p + b * Vector3(0, s * (h / 2.0 + 0.05), 0.035), VALK, rot)
		# verhot
		e.laatikko(Vector3(w * 0.22, h * 0.94, 0.01), p + b * Vector3(s * w * 0.36, 0, 0.03), Color(0.62, 0.61, 0.57), rot)
	e.laatikko(Vector3(0.05, h, 0.03), p + b * Vector3(0, 0, 0.04), VALK, rot)
	for y: float in [-0.17, 0.17]:
		e.laatikko(Vector3(w, 0.04, 0.03), p + b * Vector3(0, y * h, 0.04), VALK, rot)


## Puhelinpylväät ja langat pisteiden kautta.
static func _pylvaat(r: Node3D, kohdat: Array) -> void:
	var e := S.Era.new()
	var c := Color(0.24, 0.20, 0.16)
	var kiinni: Array = []
	for p: Vector3 in kohdat:
		e.lierio(0.075, 0.12, 6.6, p + Vector3(0, 3.2, 0), c, Vector3.ZERO, 12)
		for y: float in [5.7, 6.2]:
			e.laatikko(Vector3(1.3, 0.09, 0.09), p + Vector3(0, y, 0), c)
			for x: float in [-0.55, -0.25, 0.25, 0.55]:
				e.lierio(0.022, 0.030, 0.09, p + Vector3(x, y + 0.10, 0), VALK, Vector3.ZERO, 8)
		kiinni.append(p)
	for i in kiinni.size() - 1:
		for y: float in [5.86, 6.36]:
			for x: float in [-0.55, 0.55]:
				var a: Vector3 = kiinni[i] + Vector3(x, y, 0)
				var b: Vector3 = kiinni[i + 1] + Vector3(x, y, 0)
				var prev := a
				for k in range(1, 7):
					var u := k / 6.0
					var q := a.lerp(b, u) - Vector3(0, 0.55 * 4.0 * u * (1.0 - u), 0)
					Osat.rima(e, prev, q, 0.012, 0.012, Color(0.12, 0.12, 0.12))
					prev = q
	e.valmis(r, "Pylvaat")


## Pisteaidan (riukuaita): vinot riu'ut ja tolppaparit.
static func _riukuaita(r: Node3D, a: Vector3, b: Vector3, siemen := 1) -> void:
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var d := b - a
	var n := int(d.length() / 1.3)
	var u := d.normalized()
	for i in n + 1:
		var p := a + d * (float(i) / n)
		for s: float in [-0.07, 0.07]:
			var q := p + Vector3(-u.z, 0, u.x) * s
			Osat.rima(e, q, q + Vector3(rng.randf_range(-0.05, 0.05), 1.25 + rng.randf() * 0.15, 0), 0.032, 0.026, HARMAA.lightened(rng.randf() * 0.12))
		for k in 4:
			var y := 0.20 + k * 0.25
			Osat.rima(e, p + Vector3(0, y - 0.10, 0), p + u * 2.4 + Vector3(0, y + 0.24, 0), 0.030, 0.022, HARMAA.lightened(rng.randf() * 0.18))
	e.valmis(r, "Riukuaita")


# --- Kylänraitti ----------------------------------------------------------------------------------------------------------------------------------------

const KAUPPA := Vector3(-7.6, 0, -4.0)
const TIE := [Vector2(1.6, 18), Vector2(0.6, 7), Vector2(0, 0), Vector2(-0.6, -8), Vector2(-2.6, -18), Vector2(-8.0, -30), Vector2(-19, -44)]


func _raitti_maasto() -> void:
	Maasto.luo(_juuri("raitti"), Vector2(11, 22), {"siemen": 31, "polut": [[TIE, 4.8, Maasto.SORA], [[Vector2(0, -1.5), Vector2(-4.4, -1.5)], 2.6, Maasto.SORA]], "kumpu": 1.0,
		"metsa": {"n": 90, "osuudet": Vector3(0.25, 0.25, 0.5), "h": Vector2(7, 14), "pois": [Rect2(-16, -44, 24, 30), Rect2(-13, -14, 26, 34)]},
		"puut": [[5.4, 3.0, 9.5, Forest.BIRCH, 0.0], [4.6, -7.0, 10.5, Forest.BIRCH, 0.0], [-4.2, 6.6, 8.5, Forest.BIRCH, 0.0], [3.4, -19.0, 11.0, Forest.BIRCH, 0.0], [-8.4, -19.0, 10.0, Forest.BIRCH, 0.0]],
		"ruoho": 5.0, "ruoho_h": 0.22, "tyhjat": [Rect2(-11, -12, 7, 16), Rect2(5, -14, 7, 8)], "kivet": 8})


func _raitti_talot() -> void:
	var r := _juuri("raitti")
	# Pitkä kaksikerroksinen kauppatalo vasemmalla
	var k := Node3D.new()
	k.position = KAUPPA
	r.add_child(k)
	S.laatikko(k, Vector3(6.2, 0.5, 15.2), Vector3(0, 0.25, 0), B.mat(Color(0.40, 0.39, 0.37)))
	Esineet.rimaseinat(k, Vector3(6, 4.9, 15), Vector3(0, 0.45 + 2.45, 0), Color(0.70, 0.62, 0.44), 0.22)
	Esineet.harjakatto(k, Vector3(0, 5.35, 0), 6.0, 15.0, 27.0, Color(0.22, 0.20, 0.19), Color(0.66, 0.58, 0.42))
	var e := S.Era.new()
	for i in 6:
		var z := -6.2 + i * 2.48
		_ikkuna(e, Vector3(3.0, 4.05, z), VAS)
		if i != 3:
			_ikkuna(e, Vector3(3.0, 1.75, z), VAS)
	for x: float in [-1.5, 1.5]:
		_ikkuna(e, Vector3(x, 4.05, 7.5), Vector3(0, 0, 1))
		_ikkuna(e, Vector3(x, 1.75, 7.5), Vector3(0, 0, 1))
	# Kaupan ovi, portaat ja katos
	e.laatikko(Vector3(0.05, 2.15, 1.05), Vector3(3.02, 1.60, 1.24), Color(0.20, 0.15, 0.11))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.07, 2.30, 0.12), Vector3(3.04, 1.62, 1.24 + s * 0.58), VALK)
		e.lierio(0.055, 0.055, 2.4, Vector3(4.25, 1.70, 1.24 + s * 1.05), VALK, Vector3.ZERO, 12)
		e.laatikko(Vector3(1.25, 0.07, 0.07), Vector3(3.65, 1.42, 1.24 + s * 1.05), VALK)
	for i in 3:
		e.laatikko(Vector3(1.35 + 0.30 * i, 0.18, 2.3), Vector3(3.6 + 0.15 * i, 0.45 - 0.18 * i, 1.24), HARMAA.lightened(0.12 - 0.03 * i))
	e.laatikko(Vector3(1.6, 0.08, 2.6), Vector3(3.7, 2.95, 1.24), Color(0.24, 0.22, 0.21), Vector3(0, 0, -9))
	e.valmis(k, "Kaupan listat")
	var kyltti := B.sign_plate(k, "SEKATAVARAKAUPPA", Color(0.12, 0.12, 0.13), VALK, 0.44, 88, VALK, "antiikva", {"laji": Kyltit.PUU, "ruuvit": 0.0})
	kyltti.position = Vector3(3.07, 2.93, -2.2)
	kyltti.rotation.y = PI / 2.0
	# Aitta oikealla ja talot tien mutkassa
	Esineet.hirsimokki(r, Vector3(8.2, 0, -10.0), Vector3(5.4, 2.6, 5.6), {}, Color(0.30, 0.27, 0.24), 0.55, false)
	for q: Array in [[Vector3(5.6, 0, -24.0), Vector3(6.4, 3.4, 9.0), Color(0.44, 0.18, 0.13), 30.0], [Vector3(-11.5, 0, -21.0), Vector3(6.0, 3.2, 8.0), Color(0.72, 0.66, 0.50), 30.0], [Vector3(-3.5, 0, -39.0), Vector3(8.0, 4.4, 7.0), Color(0.80, 0.77, 0.66), 32.0]]:
		var t := Node3D.new()
		t.position = q[0]
		r.add_child(t)
		var m: Vector3 = q[1]
		Esineet.rimaseinat(t, m, Vector3(0, 0.3 + m.y / 2.0, 0), q[2], 0.24)
		Esineet.harjakatto(t, Vector3(0, 0.3 + m.y, 0), m.x, m.z, q[3], Color(0.20, 0.18, 0.17), q[2])
		var te := S.Era.new()
		for s: float in [-1.0, 1.0]:
			_ikkuna(te, Vector3(s * m.x * 0.27, 1.75, m.z / 2.0), Vector3(0, 0, 1))
			for z: float in [-0.27, 0.27]:
				_ikkuna(te, Vector3(s * m.x / 2.0, 1.75, z * m.z), Vector3(s, 0, 0))
		te.valmis(t, "Listat")


const VAS := Vector3(1, 0, 0)


func _raitti_pienet() -> void:
	var r := _juuri("raitti")
	_pylvaat(r, [Vector3(4.1, 0, 7.5), Vector3(3.4, 0, -4.0), Vector3(1.9, 0, -16.0), Vector3(-2.6, 0, -28.0), Vector3(-12.0, 0, -39.0)])
	Esineet.saleaita(r, Vector3(4.6, 0, 11.0), Vector3(4.2, 0, -1.0), 1.0, VALK)
	var e := S.Era.new()
	# Makkaratelineen orsi kaupan seinässä, tynnyri, maitotonkat ja penkki
	var p := KAUPPA + Vector3(3.0, 0, 4.4)
	e.laatikko(Vector3(0.06, 0.06, 1.5), p + Vector3(0.36, 2.05, 0), HARMAA)
	for s: float in [-0.7, 0.7]:
		e.laatikko(Vector3(0.40, 0.05, 0.05), p + Vector3(0.18, 2.05, s), HARMAA)
	for i in 5:
		for k in 5:
			e.lierio(0.030, 0.030, 0.13, p + Vector3(0.36, 1.92 - k * 0.145, -0.55 + i * 0.27), Color(0.30, 0.13, 0.09).lightened(0.05 * (k % 2)), Vector3(4.0 * (k % 2) - 2.0, 0, 5), 10)
	for q: Vector3 in [Vector3(-3.9, 0, 2.3), Vector3(-3.7, 0, 2.85)]:
		e.lierio(0.16, 0.18, 0.46, q + Vector3(0, 0.23, 0), Color(0.60, 0.61, 0.60), Vector3.ZERO, 18)
		e.lierio(0.10, 0.15, 0.12, q + Vector3(0, 0.52, 0), Color(0.60, 0.61, 0.60), Vector3.ZERO, 18)
		e.lierio(0.12, 0.12, 0.05, q + Vector3(0, 0.60, 0), Color(0.55, 0.56, 0.55), Vector3.ZERO, 18)
	var ty := Vector3(-3.95, 0, -6.2)
	e.lierio(0.27, 0.27, 0.42, ty + Vector3(0, 0.21, 0), HARMAA, Vector3.ZERO, 18)
	e.lierio(0.27, 0.27, 0.42, ty + Vector3(0, 0.63, 0), HARMAA, Vector3.ZERO, 18)
	for y: float in [0.12, 0.42, 0.74]:
		e.lierio(0.29, 0.29, 0.04, ty + Vector3(0, y, 0), Color(0.12, 0.12, 0.12), Vector3.ZERO, 18)
	var pe := Vector3(-4.1, 0, -4.4)
	e.laatikko(Vector3(0.38, 0.05, 1.8), pe + Vector3(0, 0.46, 0), HARMAA.lightened(0.1))
	for s: float in [-0.75, 0.75]:
		e.laatikko(Vector3(0.32, 0.44, 0.06), pe + Vector3(0, 0.22, s), HARMAA)
	e.valmis(r, "Raitin tavarat")


## 0–11,5 s: raitti tien suunnassa, hevonen ja rattaat tulevat kohti. 11,5–22 s: kaupan edessä Eino tervehtii Ainoa ja koira katsoo makkaroita.
func _raitti(t: float) -> void:
	_saa(38.0, 35.0, 1.45, 0.46, Color(0.45, 0.60, 0.78), Color(0.88, 0.90, 0.92))
	var u := t - 11.5
	if u < 0.0:
		_kuvaa(Vector3(2.7, 1.62, 11.0), Vector3(-0.9, 1.75, -4.0), 42.0)
	else:
		_kuvaa(Vector3(1.5 - 0.02 * u, 1.45, 3.3), Vector3(-4.2, 1.22, -1.15), 40.0)
	# Rattaat: kohti kameraa ja ohi vasemmalta
	_aja_rattaita([[-3.0, Vector3(-5.6, 0, -26.0)], [1.0, Vector3(-2.4, 0, -18.0)], [6.0, Vector3(-0.7, 0, -6.0)], [11.5, Vector3(0.3, 0, 8.5)], [14.5, Vector3(1.0, 0, 16.0)]], t)
	_rattaat.visible = t < 14.0
	_kulje("emanta", [[0.0, Vector3(-2.7, 0, 6.6)], [11.5, Vector3(-3.2, 0, -7.2)]] if u < 0.0 else [[11.5, Vector3(-6.2, 0, -14.0)], [22.0, Vector3(-9.0, 0, -26.0)]], t)
	_kulje("tytto", [[0.0, Vector3(-2.0, 0, 6.4)], [11.5, Vector3(-2.5, 0, -7.4)]] if u < 0.0 else [[11.5, Vector3(-5.6, 0, -14.0)], [22.0, Vector3(-8.4, 0, -26.0)]], t)
	var kau: Node3D = _h["kauppias"]
	# Kauppias ovella kädet lanteilla
	kau.position = KAUPPA + Vector3(3.62, 0.54, 1.24)
	kau.rotation.y = B.yaw_to(Vector3(1, 0, 0.35))
	kau.play("Idle", 0.0)
	_lanteille(kau, "_l")
	_lanteille(kau, "_r")
	if u < 0.0:
		_kulje("eino", [[0.0, Vector3(3.0, 0, -13.0)], [11.5, Vector3(2.6, 0, 1.6)]], t)
		_kulje("aino", [[0.0, Vector3(-0.4, 0, -22.0)], [11.5, Vector3(-2.6, 0, -9.0)]], t)
		_koira_paikalle(Vector3(-3.0, 0, 1.5), Vector3(-1, 0, -0.3), "Idle")
		return
	# Eino nojaa katoksen tolppaan ja kohottaa kättä lipan luo, kun Aino kulkee ohi
	var ei: Node3D = _h["eino"]
	ei.position = Vector3(-3.45, 0, -0.95)
	var ai_x: Array = [[11.5, Vector3(-1.4, 0, -7.6)], [16.0, Vector3(-1.7, 0, -1.9)], [17.6, Vector3(-1.7, 0, -1.75)], [22.0, Vector3(-1.2, 0, 4.2)]]
	var ap := _kohta(ai_x, t)
	ei.rotation.y = B.yaw_to((ap - ei.position) * Vector3(1, 0, 1))
	ei.play("Idle", 0.0)
	var nosto := smoothstep(14.2, 14.9, t) * (1.0 - smoothstep(17.4, 18.2, t))
	ei.set_override("spine_02", Vector3.RIGHT, -0.24 * nosto)
	if nosto > 0.01:
		var paa: Vector3 = ei.bone_position("Head")
		ei.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", paa + Vector3(0.14, 0.07, -0.17), paa + Vector3(0.55, -0.15, 0.05))
		ei.set_ik_weight("arm_r", nosto)
	else:
		ei.clear_ik_chain("arm_r")
	_kulje("aino", ai_x, t, Vector3(-1, 0, 0.1))
	var ka := smoothstep(14.5, 15.4, t) * (1.0 - smoothstep(18.6, 19.6, t))
	(_h["aino"] as Node3D).set_override("Head", Vector3.UP, 0.75 * ka * (1.0 if t < 17.6 else 1.35))
	# Koira hiipii makkaroiden alle ja nousee kurkottamaan
	_koira_reitti([[11.5, Vector3(-2.2, 0, 3.6)], [14.5, Vector3(-3.5, 0, 1.2)], [16.5, Vector3(-3.95, 0, 0.35)]], t, 1.0, Vector3(-1, 0, -0.35), "Idle_2_HeadLow" if t < 19.0 else "Idle")


# --- Makkaravaras ---------------------------------------------------------------------------------------------------------------------------------------

const KAIVO := Vector3(0, 0, -0.6)


func _varas_maasto() -> void:
	Maasto.luo(_juuri("varas"), Vector2(20, 10), {"siemen": 8, "polut": [[[Vector2(-40, 1.2), Vector2(-8, 1.4), Vector2(8, 1.4), Vector2(40, 0.8)], 2.4, Maasto.POLKU]], "kumpu": 1.6,
		"metsa": {"n": 110, "osuudet": Vector3(0.3, 0.45, 0.25), "h": Vector2(8, 15), "pois": [Rect2(-24, -26, 48, 40)]}, "ruoho": 7.0, "ruoho_h": 0.24,
		"tyhjat": [Rect2(-2.4, -3.0, 4.8, 4.8)], "puut": [[-9.5, -4.6, 9.0, Forest.BIRCH, 0.0], [10.5, -5.0, 10.0, Forest.BIRCH, 0.0]], "kivet": 6})


func _varas_kalusteet() -> void:
	var r := _juuri("varas")
	_riukuaita(r, Vector3(-22, 0, -3.4), Vector3(22, 0, -3.8), 3)
	# Heinäseipäät niityllä
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var e := S.Era.new()
	for i in 11:
		var p := Vector3(-19.0 + i * 3.9 + rng.randf_range(-0.6, 0.6), 0, -8.0 - (i % 3) * 4.2 + rng.randf_range(-0.5, 0.5))
		p.y = 0.15
		var h := rng.randf_range(1.9, 2.3)
		e.lierio(0.03, 0.04, h + 0.5, p + Vector3(0, (h + 0.5) / 2.0, 0), HARMAA, Vector3.ZERO, 8)
		for k in 9:
			var y := 0.40 + (h - 0.40) * k / 8.0
			var s := 0.56 * (1.0 - 0.62 * pow(k / 8.0, 1.6))
			e.pallo(1.0, p + Vector3(rng.randf_range(-0.05, 0.05), y, rng.randf_range(-0.05, 0.05)), Color(0.60, 0.55, 0.33).lightened(rng.randf_range(-0.04, 0.04)), Vector3(s, 0.42, s * rng.randf_range(0.9, 1.05)))
		for k in 150:
			var a := rng.randf() * TAU
			var y := rng.randf_range(0.25, h)
			var s := 0.60 * (1.0 - 0.60 * pow((y - 0.25) / h, 1.5))
			e.laatikko(Vector3(0.012, 0.30, 0.012), p + Vector3(cos(a) * s, y - 0.06, sin(a) * s), Color(0.68, 0.62, 0.38).lightened(rng.randf_range(-0.12, 0.1)), Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)))
	e.valmis(r, "Heinaseipaat")
	# Vinttikaivo: hirsikehä, kansi, vintti ja sanko
	var kaivo := Node3D.new()
	kaivo.position = KAIVO
	r.add_child(kaivo)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var c := HARMAA.lightened(0.05 * (i % 2))
			S.puu(kaivo, Vector3(1.36, 0.15, 0.13), Vector3(0, 0.08 + i * 0.15, s * 0.52), c, Vector3.ZERO, 0.8)
			S.puu(kaivo, Vector3(0.13, 0.15, 1.36), Vector3(s * 0.52, 0.08 + i * 0.15 + 0.02, 0), c.darkened(0.05), Vector3.ZERO, 0.8)
	S.puu(kaivo, Vector3(1.0, 0.04, 0.60), Vector3(0, 0.80, -0.22), HARMAA.lightened(0.12), Vector3.ZERO, 0.8)
	S.laatikko(kaivo, Vector3(0.9, 0.02, 0.9), Vector3(0, 0.40, 0), B.mat(Color(0.02, 0.02, 0.025)))
	var v := S.Era.new()
	for s: float in [-0.10, 0.10]:
		Osat.rima(v, Vector3(-2.4 + s, 0, -1.2), Vector3(-2.4 + s * 0.8, 3.3, -1.2), 0.10, 0.07, HARMAA)
	Osat.rima(v, Vector3(-4.8, 1.75, -2.1), Vector3(0.1, 4.75, -0.05), 0.09, 0.045, HARMAA.lightened(0.05))
	v.laatikko(Vector3(0.5, 0.4, 0.4), Vector3(-4.7, 1.70, -2.05), Color(0.32, 0.31, 0.30), Vector3(0, 25, 30))
	Osat.rima(v, Vector3(0.1, 4.73, -0.05), Vector3(0.14, 1.22, 0.0), 0.016, 0.016, HARMAA)
	v.lierio(0.15, 0.12, 0.26, Vector3(0.14, 0.95, 0.10), HARMAA.lightened(0.15), Vector3.ZERO, 16)
	for y: float in [0.88, 1.03]:
		v.lierio(0.152, 0.145, 0.025, Vector3(0.14, y, 0.10), Color(0.15, 0.15, 0.15), Vector3.ZERO, 16)
	v.valmis(kaivo, "Vintti")


## 0–7 s: koira juoksee makkarat suussa, kauppias, konstaapeli ja emäntä perässä. 7–14 s: kaivon ympäri, koira livahtaa etualalle.
## 14–22 s: koira syö rauhassa, takaa-ajajat puuskuttavat; lopussa koira lähtee ja muut perään.
func _varas(t: float) -> void:
	_saa(46.0, -40.0, 1.5, 0.46, Color(0.42, 0.58, 0.78), Color(0.90, 0.92, 0.93))
	var jono := ["koira", "kauppias", "konstaapeli", "emanta"]
	if t < 7.0:
		var x := -13.0 + t * 4.3
		_kuvaa(Vector3(x * 0.62, 1.55, 8.4), Vector3(x - 1.8, 0.95, 1.2), 40.0)
		for i in 4:
			var ps := [[0.0, Vector3(-13.0 - i * 1.7, 0, 1.3 + 0.12 * (i % 2))], [7.0, Vector3(17.1 - i * 1.7, 0, 1.2)]]
			if i == 0:
				_koira_reitti(ps, t, 1.4)
			else:
				_kulje(jono[i], ps, t)
	elif t < 14.0:
		_kuvaa(Vector3(0.6, 2.25, 8.0), Vector3(0.0, 0.85, 0.2), 42.0)
		var k := t - 7.0
		for i in 4:
			var a := func(q: float) -> Vector3:
				var w := q * 1.95 - i * 0.80
				return KAIVO + Vector3(cos(w), 0, sin(w)) * (1.95 if i != 0 else 1.75)
			if i == 0 and k > 4.6:
				var alku: Vector3 = a.call(4.6)
				_koira_reitti([[11.6, alku], [12.2, Vector3(1.9, 0, 2.2)], [13.2, Vector3(0.0, 0, 5.0)], [14.0, Vector3(-0.75, 0, 5.4)]], t, 1.2)
			elif i == 0:
				_koira_suuntaan(a.call(k), a.call(k + 0.1) - a.call(k - 0.1), "Gallop", 1.4)
			else:
				_vie(_h[jono[i]], a.call(k), a.call(k + 0.1) - a.call(k - 0.1), 3.8)
	else:
		_kuvaa(Vector3(0.45, 0.78, 8.4), Vector3(0.12, 0.82, 0.0), 40.0)
		var paikat := [Vector3(1.75, 0, 1.4), Vector3(0.55, 0, 0.95), Vector3(-1.6, 0, 1.25)]
		var lahto := 19.6
		if t < lahto:
			_koira_paikalle(Vector3(-0.72, 0, 5.75), Vector3(1.0, 0, 0.35), "Eating" if t < 18.6 else "Idle")
			for i in 3:
				var ch: Node3D = _h[jono[i + 1]]
				ch.position = paikat[i]
				ch.rotation.y = B.yaw_to(Vector3(-0.72, 0, 5.75) - paikat[i])
				ch.play("Idle", 0.12, 1.3)
			_puuskuta(_h["kauppias"], t)
			_lanteille(_h["konstaapeli"], "_l")
			_pyyhi_otsaa(_h["konstaapeli"], t)
			_heristaa(_h["emanta"], t)
		else:
			for n: String in ["kauppias", "konstaapeli", "emanta"]:
				_kadet_irti(_h[n])
			_koira_reitti([[lahto, Vector3(-0.72, 0, 5.75)], [20.0, Vector3(0.0, 0, 5.4)], [21.2, Vector3(5.6, 0, 3.0)], [22.0, Vector3(10.0, 0, 2.6)]], t, 1.4)
			for i in 3:
				_kulje(jono[i + 1], [[lahto + 0.25 + 0.15 * i, paikat[i]], [22.4 + 0.15 * i, paikat[i] + Vector3(10.0, 0, 0.8)]], t)
	if t < 14.0:
		for n: String in ["kauppias", "konstaapeli", "emanta"]:
			_kadet_irti(_h[n])
		_heristaa(_h["emanta"], t)
	_makkarajono(t)


## Makkarat koiran suussa: ensimmäinen hampaissa, loput laahaavat perässä koiran kulkemaa reittiä.
func _makkarajono(_t: float) -> void:
	var b := _koira.basis.orthonormalized()
	var suu := _koira.position + b * Vector3(0, 0.42, -0.50)
	var syo: bool = _koira_nyt == "Eating"
	if syo:
		suu = _koira.position + b * Vector3(0, 0.05, -0.62)
	var vauhti: bool = _koira_nyt == "Gallop"
	for i in _makkarat.size():
		var u := (i + 0.5) * 0.135
		var y := 0.06
		var p: Vector3
		var suunta: Vector3
		if vauhti:
			y = maxf(0.42 - u * 0.62 + 0.05 * sin(aika * 16.0 - i * 0.9), 0.05)
			p = suu + b * Vector3(0.13 + 0.03 * i + 0.03 * sin(aika * 14.0 - i), 0, u)
			p.y = y
			suunta = b * Vector3(0.2, -0.55 if y > 0.06 else 0.0, 1.0)
		else:
			var a := 0.5 + i * 0.75
			p = suu + b * Vector3(cos(a) * 0.05 * i + 0.02 * i, 0, -0.05 - 0.035 * i * absf(sin(a)))
			p.y = maxf(suu.y - u * 1.1, 0.04) if not syo else 0.045
			suunta = b * Vector3(sin(a), 0.0, cos(a))
		var z := suunta.normalized()
		var x := Vector3.UP.cross(z).normalized()
		_makkarat[i].transform = Transform3D(Basis(x, z.cross(x), z), p)
		_makkarat[i].visible = not syo or float(i) > (aika - float(osa().alku) - 14.0) / 5.0 * _makkarat.size()


# --- Lavatanssit ------------------------------------------------------------------------------------------------------------------------------------------

const LAVA_Y := 0.34
const LAVA_K := Vector2(4.9, 3.7)


func _lava_maasto() -> void:
	Maasto.luo(_juuri("lava"), Vector2(9, 7), {"siemen": 12, "polut": [[[Vector2(0, 14), Vector2(0, 5)], 2.0, Maasto.POLKU]], "vedet": [{"alue": Rect2(-95, -95, 190, 86.0), "y": -0.3, "syv": 1.2, "ranta": 1.6, "mutka": 0.6, "aalto": 0.4, "lapi": 0.25, "pohja": Maasto.SORA}],
		"avoin": Vector2(0, -1), "selka": 75.0, "metsa": {"n": 70, "osuudet": Vector3(0.6, 0.05, 0.35), "h": Vector2(9, 15), "pois": [Rect2(-9, -60, 18, 80)]},
		"puut": [[-6.6, -4.6, 12.5, Forest.PINE, 0.0], [6.9, -5.0, 13.0, Forest.PINE, 0.0], [7.6, -6.6, 9.5, Forest.BIRCH, 0.0], [-8.0, 1.4, 11.0, Forest.PINE, 0.0], [8.4, 1.0, 10.0, Forest.BIRCH, 0.0]],
		"ruoho": 5.0, "ruoho_h": 0.2, "tyhjat": [Rect2(-5.4, -4.4, 10.8, 8.4)], "kivet": 5})


func _lava_rakenteet() -> void:
	var r := _juuri("lava")
	var k := LAVA_K
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in 33:
		S.puu(r, Vector3(k.x * 2.0, 0.05, k.y * 2.0 / 33.0 - 0.006), Vector3(0, LAVA_Y - 0.025, -k.y + (i + 0.5) * k.y * 2.0 / 33.0), Color(0.56, 0.47, 0.35).lightened(rng.randf_range(-0.08, 0.08)), Vector3.ZERO, 0.6)
	S.puu(r, Vector3(k.x * 2.0, 0.20, 0.06), Vector3(0, LAVA_Y - 0.13, k.y + 0.02), HARMAA)
	for s: float in [-1.0, 1.0]:
		S.puu(r, Vector3(0.06, 0.20, k.y * 2.0), Vector3(s * (k.x + 0.02), LAVA_Y - 0.13, 0), HARMAA)
	var e := S.Era.new()
	# Kaide: tolpat, johteet ja ristikot; edessä aukko
	var reunat := [[Vector3(-k.x, 0, k.y), Vector3(-k.x, 0, -k.y)], [Vector3(-k.x, 0, -k.y), Vector3(k.x, 0, -k.y)], [Vector3(k.x, 0, -k.y), Vector3(k.x, 0, k.y)], [Vector3(-k.x, 0, k.y), Vector3(-2.9, 0, k.y)], [Vector3(2.9, 0, k.y), Vector3(k.x, 0, k.y)]]
	for q: Array in reunat:
		var a: Vector3 = q[0] + Vector3(0, LAVA_Y, 0)
		var d: Vector3 = q[1] - q[0]
		var n := maxi(1, roundi(d.length() / 1.65))
		for i in n + 1:
			e.laatikko(Vector3(0.09, 0.98, 0.09), a + d * i / n + Vector3(0, 0.49, 0), VALK)
		for y: float in [0.94, 0.14]:
			Osat.rima(e, a + Vector3(0, y, 0), a + d + Vector3(0, y, 0), 0.075, 0.05, VALK)
		for i in n:
			var p := a + d * i / n
			var p2 := a + d * (i + 1) / n
			Osat.rima(e, p + Vector3(0, 0.16, 0), p2 + Vector3(0, 0.92, 0), 0.045, 0.03, VALK)
			Osat.rima(e, p + Vector3(0, 0.92, 0), p2 + Vector3(0, 0.16, 0), 0.045, 0.03, VALK)
	# Salot, lyhtynauhat ja lippu
	var salot := [Vector3(-k.x, 0, k.y), Vector3(k.x, 0, k.y), Vector3(k.x, 0, -k.y), Vector3(-k.x, 0, -k.y)]
	for p: Vector3 in salot:
		e.lierio(0.035, 0.05, 3.5, p + Vector3(0, LAVA_Y + 1.75, 0), HARMAA.lightened(0.2), Vector3.ZERO, 10)
	for i in 4:
		var a: Vector3 = salot[i] + Vector3(0, LAVA_Y + 3.4, 0)
		var b: Vector3 = salot[(i + 1) % 4] + Vector3(0, LAVA_Y + 3.4, 0)
		var prev := a
		for j in range(1, 13):
			var u := j / 12.0
			var q := a.lerp(b, u) - Vector3(0, 0.55 * 4.0 * u * (1.0 - u), 0)
			Osat.rima(e, prev, q, 0.008, 0.008, Color(0.1, 0.1, 0.1))
			if j % 2 == 1:
				e.lierio(0.09, 0.09, 0.20, q - Vector3(0, 0.16, 0), [Color(0.95, 0.93, 0.85), Color(0.75, 0.30, 0.25), Color(0.85, 0.80, 0.55)][j % 3], Vector3.ZERO, 12)
				for y: float in [-0.05, -0.27]:
					e.lierio(0.055, 0.055, 0.02, q + Vector3(0, y, 0), Color(0.12, 0.12, 0.12), Vector3.ZERO, 12)
			prev = q
	# Soittajan koroke ja penkit
	e.laatikko(Vector3(2.0, 0.26, 1.3), Vector3(-3.35, LAVA_Y + 0.13, -2.85), HARMAA.lightened(0.08))
	e.laatikko(Vector3(0.44, 0.04, 0.44), SOITTAJA + Vector3(0, 0.45, 0), HARMAA.lightened(0.2))
	for sx: float in [-0.18, 0.18]:
		for sz: float in [-0.18, 0.18]:
			e.laatikko(Vector3(0.04, 0.44, 0.04), SOITTAJA + Vector3(sx, 0.22, sz), HARMAA.lightened(0.15))
	e.valmis(r, "Lava")
	# Juhannuskoivut tolppien juurella
	for p: Vector3 in [Vector3(-k.x + 0.2, LAVA_Y, k.y - 0.2), Vector3(k.x - 0.2, LAVA_Y, k.y - 0.2)]:
		var o := S.Era.new()
		for i in 6:
			var a := TAU * i / 6.0 + rng.randf()
			var karki := p + Vector3(cos(a) * 0.42, rng.randf_range(1.5, 2.2), sin(a) * 0.42)
			Osat.rima(o, p, karki, 0.02, 0.02, Color(0.80, 0.78, 0.72))
			for j in 70:
				var q := p.lerp(karki, rng.randf_range(0.35, 1.05)) + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.12, 0.12), rng.randf_range(-0.2, 0.2))
				o.laatikko(Vector3(0.050, 0.002, 0.060), q, Color(0.22, 0.38, 0.13).lightened(rng.randf_range(0.0, 0.2)), Vector3(rng.randf_range(-70, 70), rng.randf_range(0, 360), rng.randf_range(-70, 70)))
		o.valmis(r, "Koivut")


const SOITTAJA := Vector3(-3.35, LAVA_Y + 0.26, -2.75)
const ISKU := 60.0 / 168.0  # valssin isku


## 0–12 s: lava kauempaa, kolme paria kiertää. 12–22 s: Eino ja Aino lähikuvassa.
func _lava(t: float) -> void:
	_saa(17.0, 128.0, 1.6, 0.52, Color(0.50, 0.58, 0.70), Color(0.95, 0.90, 0.82))
	var parit := [["eino", "aino"], ["poika", "tytto"], ["konstaapeli", "emanta"]]
	for i in 3:
		var a := t * 0.42 + i * TAU / 3.0 + 0.3
		var c := Vector3(cos(a) * 2.55 + 0.45, LAVA_Y, -sin(a) * 1.75 + 0.25)
		_pari(_h[parit[i][0]], _h[parit[i][1]], c, t * 2.0 + i * 1.3, t + i * 0.07)
	if t < 12.0:
		_kuvaa(Vector3(0.9 - 0.05 * t, 2.0, 9.4), Vector3(0.1, 1.45, -0.6), 38.0)
	else:
		var a := t * 0.42 + 0.3
		var c := Vector3(cos(a) * 2.55 + 0.45, LAVA_Y, -sin(a) * 1.75 + 0.25)
		_kuvaa(c * Vector3(0.7, 0, 0.35) + Vector3(0.25, 1.72, 4.7), c + Vector3(0, 1.12, 0), 37.0)
	# Harmonikansoittaja korokkeella
	var uk: Node3D = _h["ukko"]
	if not uk.has_meta("istuu"):
		uk.set_meta("istuu", true)
		uk.play("Sitting_Idle", 0.0)
		Pose.seat(uk, Vector3(0.62, 0, 0.78).normalized(), SOITTAJA + Vector3(0, 0.47, 0))
		Pose.feet_to_floor(uk, SOITTAJA.y, Vector3(0.62, 0, 0.78).normalized())
	_soita_hanuria(uk, t)
	# Kauppias ja koira katsomassa kaiteen vieressä
	var ka: Node3D = _h["kauppias"]
	ka.position = Vector3(4.05, LAVA_Y, -2.7)
	ka.rotation.y = B.yaw_to(Vector3(-1, 0, 0.8))
	ka.play("Idle", 0.0)
	ka.set_override("spine_01", Vector3.FORWARD, 0.05 * sin(t * TAU / (ISKU * 6.0)))
	_lanteille(ka, "_l")
	_lanteille(ka, "_r")
	_koira_paikalle(Vector3(3.35, LAVA_Y, -3.0), Vector3(-1, 0, 0.6), "Idle")


## Valssipari: hahmot vastakkain, miehen vasen ja naisen oikea käsi yhdessä sivulla, miehen oikea naisen selässä ja naisen vasen miehen
## olkapäällä. Jalat astuvat yhdessä: toisen eteen on toisen taakse.
func _pari(m: Node3D, n: Node3D, c: Vector3, kulma: float, t: float) -> void:
	var d := Vector3(sin(kulma), 0, cos(kulma))
	var vali := 0.225
	var vaihe := t / (ISKU * 6.0) * TAU
	var bob := Vector3(0, 0.020 * absf(sin(vaihe * 1.5)), 0)
	m.position = c - d * vali + bob
	n.position = c + d * vali + bob
	m.rotation.y = B.yaw_to(d)
	n.rotation.y = B.yaw_to(-d)
	for ch: Node3D in [m, n]:
		ch.play("Idle", 0.0)
	var vas := Vector3.UP.cross(d).normalized()  # miehen vasen
	var hartia := (m.position + m.basis * (m.bone_position("upperarm_l") as Vector3)).y
	var yhdessa := c + vas * 0.56 + Vector3(0, minf(hartia, (n.position + n.basis * (n.bone_position("upperarm_r") as Vector3)).y) - c.y - 0.02 + 0.03 * sin(vaihe), 0)
	var selka := n.position + d * 0.10 - vas * 0.07 + Vector3(0, (n.bone_position("spine_03") as Vector3).y + 0.02, 0)
	var olka := m.position + m.basis * (m.bone_position("upperarm_r") as Vector3) + Vector3(0, 0.055, 0) + d * 0.02
	_kasi(m, "_l", yhdessa - d * 0.015, m.position + vas * 0.7 + Vector3(0, 1.0, 0))
	_kasi(n, "_r", yhdessa + d * 0.015, n.position + vas * 0.7 + Vector3(0, 1.0, 0))
	_kasi(m, "_r", selka, c - vas * 0.75 + Vector3(0, 1.05, 0))
	_kasi(n, "_l", olka, c - vas * 0.70 + d * 0.1 + Vector3(0, 1.0, 0))
	for ch: Node3D in [m, n]:
		var sk: Skeleton3D = ch.skeleton
		var nilkka: float = (ch.model.transform * sk.transform * sk.get_bone_global_rest(sk.find_bone("foot_l")).origin).y
		var suunta := 1.0 if ch == m else -1.0
		for lr: String in ["_l", "_r"]:
			var s := -1.0 if lr == "_l" else 1.0
			# Miehen vasen ja naisen oikea ovat samalla puolella paria ja astuvat samaan suuntaan
			var puoli := s * suunta
			var askel := 0.13 * sin(vaihe + (0.0 if puoli < 0.0 else PI)) * suunta
			var nosto := 0.045 * maxf(0.0, cos(vaihe + (0.0 if puoli < 0.0 else PI)))
			var p := Vector3(0.095 * s, nilkka + nosto - bob.y, -askel)
			ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, p, Vector3(0.10 * s, 0.6, -1.0))
			ch.set_ik_orient("leg" + lr, Contact.foot_basis(ch, lr, true), 1.0)
	m.set_override("Head", Vector3.UP, 0.18)
	n.set_override("Head", Vector3.UP, 0.18 + 0.12 * sin(t * 0.7))


## Käsi maailman pisteeseen p, kyynärpää kohti pistettä k (filmin maailman avaruus; hahmon vanhempi on _maailma).
func _kasi(ch: Node3D, lr: String, p: Vector3, k: Vector3) -> void:
	var inv := ch.transform.affine_inverse()
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * p, inv * k)


# --- Soutu --------------------------------------------------------------------------------------------------------------------------------------------------

const VESI_Y := -0.22


func _soutu_maasto() -> void:
	var r := _juuri("soutu")
	Maasto.luo(r, Vector2(5, 3.0), {"siemen": 44, "vedet": [{"alue": Rect2(-95, -95, 190, 100.5), "y": VESI_Y, "syv": 1.5, "ranta": 1.2, "mutka": 0.5, "aalto": 0.55, "lapi": 0.12, "syva": Color(0.05, 0.07, 0.08), "pohja": Maasto.SORA}],
		"avoin": Vector2(0, -1), "selka": 90.0, "metsa": {"n": 0, "osuudet": Vector3(0.6, 0.2, 0.2), "h": Vector2(8, 13)}, "ruoho": 0.0, "kivet": 0, "kumpu": 0.4})
	var ruo: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 34:
		ruo.append(Vector2(-4.6 + rng.randf_range(-1.5, 1.6), 3.3 + rng.randf_range(-0.9, 1.0)))
	for i in 16:
		ruo.append(Vector2(4.5 + rng.randf_range(-0.7, 1.2), 3.6 + rng.randf_range(-0.6, 0.8)))
	Esineet.ruovikko(r, ruo, VESI_Y - 0.3, 6)
	Esineet.lumpeet(r, [Vector2(-1.6, 3.4), Vector2(0.4, 2.7), Vector2(2.4, 3.3), Vector2(3.2, 2.2), Vector2(-2.8, 2.4)], VESI_Y)


func _soutu_vene() -> void:
	_vene = Node3D.new()
	_juuri("soutu").add_child(_vene)
	_airot = Soutuvene.rakenna(_vene, {"vari": Color(0.30, 0.26, 0.21)})


## 0–12 s: vene lipuu lumpeiden takana auringon alla. 12–22 s: läheltä, Aino keulassa kasvot soutajaan.
func _soutu(t: float) -> void:
	_saa(9.0, 172.0, 1.5, 0.42, Color(0.42, 0.48, 0.60), Color(1.0, 0.90, 0.76))
	var x := 5.2 - t * 0.50 - 0.06 * sin(t * TAU / 2.9)
	_vene.position = Vector3(x, VESI_Y + Soutuvene.KELLUU + 0.012 * sin(t * 1.3), -3.6)
	_vene.rotation = Vector3(0.010 * sin(t * 1.7), PI / 2.0 + 0.10, 0.014 * sin(t * 1.1))
	if t < 12.0:
		_kuvaa(Vector3(0.4, 0.95, 8.6), Vector3(0.1, 0.55, -4.0), 38.0)
	else:
		_kuvaa(_vene.position + Vector3(-0.55 + 0.02 * (t - 12.0), 1.05, 4.3), _vene.position + Vector3(-0.42, 0.62, 0), 38.0)
	var vaihe := fmod(t / 2.9, 1.0)
	Soutuvene.airot(_airot, vaihe)
	# Hahmot ovat _maailma-solmun lapsia: soutajan asento lasketaan veneen avaruudessa ja siirretään
	var ei: Node3D = _h["eino"]
	var ai: Node3D = _h["aino"]
	if ei.get_parent() != _vene:
		ei.reparent(_vene, false)
		ai.reparent(_vene, false)
	Soutuvene.istu(ei, 0.40 + 0.35 * cos(vaihe * TAU))
	Soutuvene.tartu(ei, _airot)
	if not ai.has_meta("istuu"):
		ai.set_meta("istuu", true)
		ai.play("Sitting_Idle", 0.0)
		ai.anim.advance(0.01)
		Pose.seat(ai, Vector3(0, 0, 1), Vector3(0, 0.33, -1.62))
		Pose.feet_to_floor(ai, Soutuvene.LATTIA + 0.05, Vector3(0, 0, 1))
		for lr: String in ["_l", "_r"]:  # kasvot +Z: vasen käsi on veneen +X-laidalla
			var s := 1.0 if lr == "_l" else -1.0
			var inv := ai.transform.affine_inverse()
			ai.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * Vector3(s * 0.40, 0.475, -1.46), inv * Vector3(s * 0.75, 0.62, -1.95))
			ai.set_ik_orient("arm" + lr, Pose.palm_on(inv.basis * Vector3(s * 0.35, -0.12, 1.0), Vector3.DOWN, lr == "_l"), 1.0)
	ai.set_override("neck_01", Vector3.UP, 0.25 * sin(t * 0.5))


# --- Liike ------------------------------------------------------------------------------------------------------------------------------------------------------

func _kuvaa(silma: Vector3, kohde: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(silma, kohde)


## Reitin kohta hetkellä t: [[aika, Vector3], ...].
static func _kohta(r: Array, t: float) -> Vector3:
	if t <= float(r[0][0]):
		return r[0][1]
	for i in range(1, r.size()):
		if t <= float(r[i][0]):
			return (r[i - 1][1] as Vector3).lerp(r[i][1], inverse_lerp(r[i - 1][0], r[i][0], t))
	return r[r.size() - 1][1]


## Hahmo reittiä pitkin; suunta reitistä (kulmat pyöristyvät), pysähtyessä katse.
func _kulje(nimi: String, r: Array, t: float, katse := Vector3.ZERO) -> void:
	var ch: Node3D = _h[nimi]
	var d := _kohta(r, t + 0.25) - _kohta(r, t - 0.25)
	var v := d.length() / 0.5
	if t < float(r[0][0]) + 0.25 or t > float(r[r.size() - 1][0]) - 0.25:
		v = (_kohta(r, t + 0.05) - _kohta(r, t - 0.05)).length() / 0.1
	if v < 0.15 and katse != Vector3.ZERO:
		d = katse
	_vie(ch, _kohta(r, t), d, v)


func _vie(ch: Node3D, p: Vector3, d: Vector3, v: float) -> void:
	ch.position = p
	if d.length() > 0.001:
		ch.rotation.y = B.yaw_to(d)
	if v < 0.15:
		ch.play("Idle", 0.15)
	elif v < 2.3:
		ch.play("Walk", 0.12, v / 1.35)
	else:
		ch.play("Sprint" if v > 5.4 else "Jog_Fwd", 0.12, v / (6.0 if v > 5.4 else 3.0))


func _lanteille(ch: Node3D, lr: String) -> void:
	var s := -1.0 if lr == "_l" else 1.0
	var p: Vector3 = ch.bone_position("pelvis")
	var sivu := 0.20 + 0.05 * float(VAKI[ch.get_meta("nimi")].get("belly", 0.0))
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p + Vector3(s * sivu, 0.09, -0.03), p + Vector3(s * 0.75, 0.25, 0.25))


func _puuskuta(ch: Node3D, t: float) -> void:
	var h := 0.05 * sin(t * 7.0)
	ch.set_override("spine_01", Vector3.RIGHT, -0.42 + h * 0.4)
	ch.set_override("spine_02", Vector3.RIGHT, -0.36 + h)
	ch.set_override("Head", Vector3.RIGHT, 0.55)
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var polvi: Vector3 = ch.bone_position("calf" + lr)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, polvi + Vector3(s * 0.03, 0.17, -0.13), polvi + Vector3(s * 0.55, 0.5, 0.1))


func _pyyhi_otsaa(ch: Node3D, t: float) -> void:
	var p: Vector3 = ch.bone_position("Head")
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", p + Vector3(0.05 + 0.05 * sin(t * 4.0), 0.06, -0.19), p + Vector3(0.55, -0.12, -0.05))


## Emäntä heiluttaa kaulinta pään vieressä.
func _heristaa(ch: Node3D, t: float) -> void:
	var p: Vector3 = ch.bone_position("upperarm_r")
	var s := sin(t * 9.0)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", p + Vector3(0.12, 0.20 + 0.07 * s, -0.20 - 0.08 * s), p + Vector3(0.45, -0.15, 0.05))


func _kadet_irti(ch: Node3D) -> void:
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("arm" + lr)
	for b: String in ["spine_01", "spine_02", "Head"]:
		ch.set_override(b, Vector3.RIGHT, 0.0)


# --- Näyttelijät ----------------------------------------------------------------------------------------------------------------------------------------------------

func _hahmo(n: String) -> void:
	var ch := Looks.make(_maailma, VAKI[n])
	ch.set_meta("nimi", n)
	ch.play("Idle", 0.0)
	match n:
		"eino", "poika":
			Lakit.latsa(ch)
		"ukko":
			Lakit.huopahattu(ch, Color(0.14, 0.12, 0.11))
		"kauppias":  # valkoinen kauppiaantakki
			Hame.takki(ch, VAKI[n].shirt, true)
		"konstaapeli":
			Lakit.koppalakki(ch)
			Hame.takki(ch, VAKI[n].shirt)
			var vyo := MeshInstance3D.new()
			vyo.mesh = B.boxm(Vector3(0.05, 0.05, 0.015))
			vyo.material_override = K.kromi()
			ch.attach("pelvis", vyo, Vector3(0, 0.10, -0.135))
		"emanta":
			_kaulin = Node3D.new()
			var m := Muoto.new()
			var puu := K.puu(Color(0.72, 0.56, 0.36), 1)
			m.sorvi(Vector3(0, -0.21, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.013, 0.004), Vector2(0.015, 0.05), Vector2(0.011, 0.085), Vector2(0.030, 0.09), Vector2(0.032, 0.10), Vector2(0.032, 0.32), Vector2(0.030, 0.33), Vector2(0.011, 0.335), Vector2(0.015, 0.37), Vector2(0.013, 0.415), Vector2(0, 0.42)], puu, 18)
			m.solmu(_kaulin, "Kaulin")
			var ba: BoneAttachment3D = ch.attach("hand_r", _kaulin, Vector3.ZERO)
			_kaulin.transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0, 0.085, 0.10))
			ba.set_meta("pehmea", true)
			ch.set_open_hand("_r", 0.0)
	ch.visible = false
	ch.process_mode = Node.PROCESS_MODE_DISABLED
	_h[n] = ch


func _koiran_teko() -> void:
	_koira = Node3D.new()
	_koira.visible = false
	_maailma.add_child(_koira)
	var m: Node3D = KOIRA.instantiate()
	m.scale = Vector3.ONE * 0.26
	m.rotation.y = PI
	_koira.add_child(m)
	# Pystykorva mustavalkofilmille: tumma selkä, vaalea vatsa
	for q in m.find_children("*", "MeshInstance3D", true, false):
		var mi := q as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name in ["Main", "Main_Light"]:
				continue
			var o := mat.duplicate() as StandardMaterial3D
			o.albedo_color = Color(0.13, 0.10, 0.08) if mat.resource_name == "Main" else Color(0.88, 0.85, 0.78)
			mi.set_surface_override_material(i, o)
	_koira_anim = m.find_child("AnimationPlayer", true, false)
	for a: String in ["Idle", "Walk", "Gallop", "Eating", "Idle_2_HeadLow"]:
		_koira_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# Makkaranauha
	for i in 7:
		var n := Node3D.new()
		var u := Muoto.new()
		u.sorvi(Vector3(0, 0, -0.066), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.006, 0.0), Vector2(0.018, 0.008), Vector2(0.024, 0.026), Vector2(0.024, 0.106), Vector2(0.018, 0.124), Vector2(0.006, 0.132), Vector2(0, 0.132)], K.emali(Color(0.40, 0.17, 0.11)), 12)
		u.solmu(n, "Makkara")
		n.visible = false
		_maailma.add_child(n)
		_makkarat.append(n)


var _koira_nyt := ""


func _koira_suuntaan(p: Vector3, d: Vector3, anim: String, nopeus := 1.0) -> void:
	_koira.position = p
	if d.length() > 0.001:
		_koira.rotation.y = B.yaw_to(d)
	if _koira_nyt != anim:
		_koira_nyt = anim
		_koira_anim.play(anim, 0.15)
	_koira_anim.speed_scale = nopeus


func _koira_paikalle(p: Vector3, d: Vector3, anim: String) -> void:
	_koira_suuntaan(p, d, anim)


func _koira_reitti(r: Array, t: float, nopeus := 1.0, katse := Vector3.ZERO, lepo := "Idle") -> void:
	var d := _kohta(r, t + 0.12) - _kohta(r, t - 0.12)
	var v := (_kohta(r, t + 0.05) - _kohta(r, t - 0.05)).length() / 0.1
	if v < 0.1:
		_koira_suuntaan(_kohta(r, t), katse, lepo)
	else:
		_koira_suuntaan(_kohta(r, t), d, "Gallop" if v > 1.6 else "Walk", nopeus)


## Hevonen ja kaksipyöräiset heinärattaat; ukko ajaa kuorman päällä. Solmun origo hevosen alla, -Z eteen.
func _hevosen_teko() -> void:
	_rattaat = Node3D.new()
	_juuri("raitti").add_child(_rattaat)
	var h := Node3D.new()
	_rattaat.add_child(h)
	_hevonen = Hevonen.rakenna(h)
	_hevonen["juuri"] = h
	var k := Node3D.new()
	k.name = "Rattaat"
	k.position = Vector3(0, 0, 2.75)
	_rattaat.add_child(k)
	var puu := Color(0.44, 0.35, 0.25)
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * 0.78, 0.62, 0)
		k.add_child(w)
		var e := S.Era.new()
		for i in 12:
			var a := TAU * i / 12.0
			Osat.rima(e, Vector3(0, cos(a), sin(a)) * 0.07, Vector3(0, cos(a), sin(a)) * 0.56, 0.036, 0.026, puu.lightened(0.05))
		for i in 28:
			var a := TAU * i / 28.0
			e.laatikko(Vector3(0.075, 0.075, 0.142), Vector3(0, cos(a), sin(a)) * 0.575, puu, Vector3(rad_to_deg(a), 0, 0))
			e.laatikko(Vector3(0.080, 0.012, 0.142), Vector3(0, cos(a), sin(a)) * 0.615, Color(0.16, 0.16, 0.16), Vector3(rad_to_deg(a), 0, 0))
		e.lierio(0.085, 0.085, 0.26, Vector3.ZERO, puu.darkened(0.2), Vector3(0, 0, 90), 14)
		e.valmis(w, "Pyora")
		_pyorat.append(w)
	var r := S.Era.new()
	r.lierio(0.04, 0.04, 1.6, Vector3(0, 0.62, 0), Color(0.18, 0.18, 0.18), Vector3(0, 0, 90), 10)
	r.laatikko(Vector3(1.24, 0.07, 2.2), Vector3(0, 0.80, 0), puu)
	for s: float in [-1.0, 1.0]:
		Osat.rima(r, Vector3(s * 0.52, 0.80, 0.9), Vector3(s * 0.47, 1.12, -3.49), 0.045, 0.035, puu.lightened(0.05))  # aisa luokin tyveen
		for i in 6:
			Osat.rima(r, Vector3(s * 0.60, 0.82, -1.0 + i * 0.4), Vector3(s * 0.74, 1.42, -1.0 + i * 0.4), 0.030, 0.022, puu)
		Osat.rima(r, Vector3(s * 0.74, 1.40, -1.1), Vector3(s * 0.74, 1.40, 1.1), 0.036, 0.036, puu.lightened(0.05))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		r.pallo(1.0, Vector3(rng.randf_range(-0.36, 0.36), 1.02 + 0.22 * rng.randf(), rng.randf_range(-0.55, 0.95)), Color(0.62, 0.56, 0.34).lightened(rng.randf_range(-0.08, 0.08)), Vector3(0.34, 0.20, 0.34))
	for i in 420:
		var a := rng.randf() * TAU
		r.laatikko(Vector3(0.010, 0.010, 0.30), Vector3(rng.randf_range(-0.66, 0.66), 1.06 + 0.32 * rng.randf(), rng.randf_range(-0.9, 1.15)), Color(0.68, 0.62, 0.38).lightened(rng.randf_range(-0.14, 0.12)), Vector3(rng.randf_range(-35, 35), rad_to_deg(a), 0))
	r.laatikko(Vector3(1.10, 0.05, 0.34), Vector3(0, 1.30, -0.86), puu.lightened(0.08))  # istuinlauta
	r.valmis(k, "Kori")
	# Ohjakset kuskin käsistä suitsiin
	var o := S.Era.new()
	for s: float in [-1.0, 1.0]:
		Osat.rima(o, Vector3(s * 0.14, 1.62, 1.50), Vector3(s * 0.30, 1.44, -0.35), 0.008, 0.008, Color(0.10, 0.07, 0.05))
		Osat.rima(o, Vector3(s * 0.30, 1.44, -0.35), Vector3(s * 0.11, 1.62, -1.45), 0.008, 0.008, Color(0.10, 0.07, 0.05))
	o.valmis(_rattaat, "Ohjakset")


func _aja_rattaita(r: Array, t: float) -> void:
	var p := _kohta(r, t)
	var d := _kohta(r, t + 0.6) - _kohta(r, t - 0.4)
	_rattaat.position = p
	_rattaat.rotation.y = B.yaw_to(d)
	var s := 0.0  # kuljettu matka hetkeen t
	for i in range(1, r.size()):
		var a: float = r[i - 1][0]
		var b: float = r[i][0]
		s += (r[i][1] as Vector3).distance_to(r[i - 1][1]) * clampf(inverse_lerp(a, b, t), 0.0, 1.0)
	for w: Node3D in _pyorat:
		w.rotation.x = -s / 0.62
	var tr := s * TAU / 2.5
	for l: Array in _hevonen.jalat:
		var ph := tr + float(l[2])
		var flex := maxf(0.0, cos(ph))
		(l[0] as Node3D).rotation.x = 0.40 * sin(ph)
		(l[1] as Node3D).rotation.x = (-0.95 if bool(l[3]) else 0.6) * flex
	(_hevonen.juuri as Node3D).position.y = 0.03 * absf(sin(tr))
	(_hevonen.paa as Node3D).rotation.x = 0.05 * sin(tr * 2.0)
	(_hevonen.hanta as Node3D).rotation.z = 0.25 * sin(t * 2.3)
	var uk: Node3D = _h["ukko"]
	if uk.get_parent() != _rattaat:
		uk.reparent(_rattaat, false)
	if not uk.has_meta("istuu"):
		uk.set_meta("istuu", true)
		uk.play("Sitting_Idle", 0.0)
		Pose.seat(uk, Vector3(0, 0, -1), Vector3(0, 1.33, 1.90))
		Pose.feet_to_floor(uk, 0.92, Vector3(0, 0, -1))
	for lr: String in ["_l", "_r"]:
		var q := Vector3((-0.14 if lr == "_l" else 0.14), 1.62, 1.50)
		var inv := uk.transform.affine_inverse()
		uk.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * q, inv * (q + Vector3(-0.4 if lr == "_l" else 0.4, -0.2, 0.3)))


## Harmonikka: diskantti- ja bassokotelo, palje ja napit. Palje aukeaa ja sulkeutuu tahtiin.
func _hanurin_teko() -> void:
	var acc := Node3D.new()
	acc.visible = false
	_maailma.add_child(acc)
	var musta := Color(0.06, 0.055, 0.06)
	var kiilto := Color(0.80, 0.80, 0.80)
	var d := S.Era.new()
	d.laatikko(Vector3(0.10, 0.34, 0.19), Vector3.ZERO, musta)
	d.laatikko(Vector3(0.102, 0.24, 0.12), Vector3(0, 0.01, -0.02), kiilto)
	for i in 6:
		d.laatikko(Vector3(0.104, 0.008, 0.11), Vector3(0, -0.08 + i * 0.036, -0.02), musta)
	d.laatikko(Vector3(0.05, 0.30, 0.05), Vector3(0.02, 0, 0.115), musta)
	for i in 10:
		for k in 2:
			d.lierio(0.009, 0.009, 0.012, Vector3(0.048, -0.13 + i * 0.029, 0.105 + k * 0.022), VALK, Vector3(0, 0, 90), 10)
	var disk := Node3D.new()
	acc.add_child(disk)
	d.valmis(disk, "Diskantti")
	var palje := Node3D.new()
	acc.add_child(palje)
	var p := S.Era.new()
	for i in 13:
		var x := -(i + 0.5) / 13.0
		p.laatikko(Vector3(0.86 / 13.0, 0.33 - 0.022 * (i % 2), 0.18 - 0.02 * (i % 2)), Vector3(x, 0, 0), Color(0.55, 0.50, 0.42) if i % 2 == 0 else Color(0.14, 0.12, 0.11))
	p.valmis(palje, "Palje")
	var bas := Node3D.new()
	acc.add_child(bas)
	var b := S.Era.new()
	b.laatikko(Vector3(0.09, 0.34, 0.19), Vector3.ZERO, musta)
	b.laatikko(Vector3(0.012, 0.28, 0.05), Vector3(-0.055, 0, 0), Color(0.30, 0.20, 0.12))
	for i in 8:
		b.lierio(0.008, 0.008, 0.012, Vector3(-0.048, -0.12 + i * 0.034, -0.055), VALK, Vector3(0, 0, 90), 8)
	b.valmis(bas, "Basso")
	_hanuri = {"acc": acc, "palje": palje, "basso": bas}


func _soita_hanuria(uk: Node3D, t: float) -> void:
	var acc: Node3D = _hanuri.acc
	var rinta: Vector3 = uk.bone_position("spine_02")
	var auki := 0.20 + 0.11 * (0.5 - 0.5 * cos(t * TAU / (ISKU * 12.0)))
	acc.transform = uk.transform * Transform3D(Basis(), rinta + Vector3(0.0, 0.02, -0.27))
	var dx := 0.16
	(acc.get_child(0) as Node3D).position.x = dx
	(_hanuri.palje as Node3D).position.x = dx - 0.05
	(_hanuri.palje as Node3D).scale.x = auki
	(_hanuri.basso as Node3D).position.x = dx - 0.05 - auki - 0.045
	var r := acc.transform * Vector3(dx + 0.075, -0.02 + 0.03 * sin(t * 8.0), 0.12)
	var l := acc.transform * Vector3(dx - 0.05 - auki - 0.12, 0.0, 0.0)
	_kasi(uk, "_r", r, acc.transform * Vector3(0.62, -0.25, 0.35))
	_kasi(uk, "_l", l, acc.transform * Vector3(-0.72, -0.25, 0.35))
	uk.set_override("Head", Vector3.UP, 0.25 * sin(t * 0.8))
	uk.set_override("spine_02", Vector3.RIGHT, -0.05 + 0.03 * sin(t * TAU / (ISKU * 3.0)))
