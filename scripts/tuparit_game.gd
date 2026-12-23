extends Node3D
## Tuparit omassa kämpässä (rikos/porukka_tuparit.gd, docs/tarinarunko.md "Laavun porukka", osa B): humppa soi, Joni tanssii ja
## yrittää chipata golfpalloja olohuoneessa, Esa istuu ja katsoo. Tunnelma nousee sitä nopeammin, mitä kovempaa soi, mutta
## oven takana käy kuuntelija, joka on eri joka kämpässä:
##   Kiertotie  naapurin Hilkka: jokainen valitus syö takuuta
##   Gasthaus   emäntä: huone on yhdelle, vieraista tulee lisälasku
##   asema      konstaapeli Roivainen: kuumuus nousee (mopopojat tulivat kutsumatta)
## Ohjaus: volyymi portaittain (eteen/taakse), hys (hyppy) hiljentää kaikki hetkeksi, E kieltää Jonia, kun hän ottaa mailan.
## Chippi on hauska (tunnelma nousee), jos kukaan ei ole ovella. Solmu on kämpän sisätilan (kamppa_interior.gd) lapsi.

signal finished(r: Dictionary)

const Lahjat := preload("res://scripts/tupari_lahjat.gd")
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Amikset := preload("res://scripts/rikos/amikset.gd")

const KESTO := 92.0
const KELLO := Vector2(19.5 * 60.0, 22.0 * 60.0)
const PORTAITA := 10
const RADIO_K := 0.9  # radiopaneelin koko: mahtuu vasempaan alakulmaan näppäinohjeen viereen
const RAJA := 0.3  # melu, jonka kuuntelija vielä sietää
const HYS_KESTO := 2.6
const HYS_TAUKO := 1.6
const VAROITUKSIA := 3
const CHIP_AIKOO := 1.7
const BIISIT := ["01_Sakkijarven_polkka", "08_Immu-polkka", "07_Kylan_jenkka"]
const HILKKA := {"model": "female", "shirt": Color(0.78, 0.5, 0.62), "pants": Color(0.78, 0.5, 0.62), "shoes": Color(0.55, 0.3, 0.4), "shoe": "kavelykenka",
	"hair": "", "perm": Color(0.86, 0.84, 0.8), "hair_color": Color(0.8, 0.8, 0.78), "height": 1.58, "skin": Color(1.0, 0.9, 0.86), "bulk": 0.3,
	"belly": 0.35, "lap_skirt": true, "shorts_y": 0.5, "bare_skin": Color(0.62, 0.48, 0.4), "shoulders": -0.4, "muscle": -1.0}
const EMANTA := {"model": "female", "shirt": Color(0.93, 0.92, 0.88), "pants": Color(0.2, 0.22, 0.3), "shoes": Color(0.12, 0.1, 0.1), "shoe": "kavelykenka",
	"hair": "Hair_Buns", "hair_color": Color(0.42, 0.26, 0.16), "height": 1.66, "skin": Color(1.0, 0.88, 0.8), "bulk": 0.1, "belly": 0.2,
	"shoulders": -0.3, "muscle": -0.8, "apron": Color(0.55, 0.62, 0.42)}
## Paikat huoneen kehyksessä (+Z = matala etuseinä): sankari radion vieressä, radio Sandels-korin päällä, Joni keskilattialla.
const PAIKAT := {
	"kiertotie": {"joni": Vector3(-0.75, 0, 0.55), "sina": Vector3(0.95, 0, 0.85), "radio": Vector3(0.36, 0, 0.95), "esa": "sanky", "ovi": 1.9, "z": 2.3, "x": 3.0},
	"gasthaus": {"joni": Vector3(-0.3, 0, 0.35), "sina": Vector3(1.4, 0, 0.55), "radio": Vector3(0.86, 0, 0.75), "esa": "sanky", "ovi": 1.2, "z": 2.0, "x": 2.4},
	"asema": {"joni": Vector3(-0.75, 0, 1.0), "sina": Vector3(1.15, 0, 1.05), "radio": Vector3(0.55, 0, 1.2), "esa": "sanky", "ovi": 1.5, "z": 2.6, "x": 3.0},
}
const KUULIJAT := {
	"kiertotie": {"nimi": "Hilkka", "look": HILKKA, "aani": "askel_puu", "kuka": "naapuri", "tulo": ["Tassuttelua. Hilkka tulee kuuntelemaan.", "Naapurin ovi kävi."],
		"kiinni": ["Kello on vaikka mitä! Tästä menee Raunolle sana!", "Mun astiat helisee! Takuusta lähtee!", "Nyt loppu! Menkää Siitariin mölyämään!"]},
	"gasthaus": {"nimi": "Emäntä", "look": EMANTA, "aani": "askel_puu", "kuka": "emäntä", "tulo": ["Avaimet kilisee käytävällä.", "Emäntä tekee kierroksen."],
		"kiinni": ["Montako teitä siellä on? Lisähenkilö on kakskymppiä.", "Toinenki lisähenkilö. Toiset kakskymppiä.", "Kuulkaa pojat. Siitari on auki. Tää ei oo."]},
	"asema": {"nimi": "Roivainen", "look": {}, "aani": "askel_puu", "kuka": "Roivainen", "tulo": ["Auton ovi. Raskaat askeleet portaissa.", "Taskulampun valo rapussa."],
		"kiinni": ["Poliisi. Mikä musiikki se on? Humppa? No, hiljempaa.", "Toinen huomautus. Kenen laatikoita nuo on?", "Kolmas kerta. Kävelkää Siitariin, niin mää en oo nähny mitään."]},
}
const CHIPIT := ["Kattokaa tätä! Patjalta jääkaappiin!", "Pehmee pallo. Melkeen.", "Tää on kultaa. FORE!", "Lampun ali. Yks banaani!"]
const EI := ["Joni. Ei.", "Joni. Maila alas.", "EI SISÄLLÄ."]
const HAJOSI := ["Se oli vaan muki.", "Kukkaruukku. Se kasvaa takas.", "Se oli rikki jo ennen.", "Taulu on nyt pistepalapeli."]
const ESAN := ["Hyvä kämppä. Kuuma vaan.", "Meteli kuuluu metsään asti. Eikä täällä oo metsää.", "Ovi kävi. Kuuntelen.", "Tää humppa on hyvä. Hiljaa soitettuna."]

var huone: Node3D  # kamppa_interior.gd
var variantti := "kiertotie"
var siemen := 0
var uusinta := false
var automaatti := ""  # testi: "taitava", "kova", "hiljainen"
var nopeus := 1.0

var tunnelma := 0.12
var melu := 0.0
var varoitukset := 0
var rikki := 0
var chipit := 0
var nuppi := 5
var kuulija := {"tila": "poissa", "t": 0.0, "kesto": 7.0}  # poissa, tulossa, ovella, kiinni, lahtee

var _t := 0.0
var _vaihe := "alku"
var _rng := RandomNumberGenerator.new()
var _p := {}
var _joni: Node3D
var _sina: Node3D
var _esa: Node3D
var _muut: Array = []
var _hahmo: Node3D  # kuuntelija
var _kuplat := {}
var _kupla_t := {}  # puhuja -> s jäljellä
var _maila: Node3D
var _lyonti: RefCounted
var _radio: Node3D
var _radio_kartiot: Array = []
var _pallo: MeshInstance3D
var _polku: Array = []
var _pallo_t := -1.0
var _chip := {"tila": "", "t": 0.0, "seuraava": 9.0}
var _pamaus := 0.0  # hetkellinen melu (pallo, kolahdus)
var _hys := 0.0
var _hys_cd := 0.0
var _liikaa := 0.0
var _soitin: AudioStreamPlayer3D
var _cam: Camera3D
var _ed_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _sana := ""
var _sana_t := 0.0
var _teksti := ""
var _teksti_t := 0.0
var _kuva_t := 0.0
var _loppu_t := 0.0
var _tulos := {}
var _esan_t := 14.0
var _valot: Array = []
var _lampun_kiila: SpotLight3D
var _nuotit: CPUParticles3D


func _ready() -> void:
	add_to_group("esc_lopettaa")
	if siemen != 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	_p = PAIKAT[variantti]
	_ed_cam = get_viewport().get_camera_3d()
	_rakenna_radio()
	_vieraat()
	_rakenna_kuulija()
	_kamera()
	_valaistus()
	_rakenna_hud()
	if huone.kyltti != null:
		huone.kyltti.visible = false  # ULOS-kyltti: bileistä ei kävellä ovesta, ja naapuri seisoo sen paikalla
	kuulija.kesto = 8.0
	_puhu("Joni", "TUPARIT! Laita humppa soimaan. Kovempaa!" if not uusinta else "Taas tuparit! Tää kämppä paranee joka kerta.")


func _exit_tree() -> void:
	if is_instance_valid(huone):
		huone.clear_guests()
		if is_instance_valid(huone.kyltti):
			huone.kyltti.visible = true
	if is_instance_valid(_ed_cam):
		_ed_cam.current = true


# --- Lavastus ---------------------------------------------------------------------------------------------------------

func _rakenna_radio() -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = _p.radio
	var kori := Node3D.new()  # tyhjä Sandels-kori jalustana
	n.add_child(kori)
	B.mesh(kori, B.boxm(Vector3(0.4, 0.26, 0.28)), Vector3(0, 0.13, 0), Looks.SANDELS_BOX)
	B.mesh(kori, B.boxm(Vector3(0.405, 0.05, 0.285)), Vector3(0, 0.2, 0), Looks.SANDELS_GOLD)
	Lahjat.painatus(kori, "SANDELS", Vector3(0, 0.1, 0.1415), 0.075, Looks.SANDELS_INK)
	_radio = Node3D.new()  # kasettiradio: kuori, kaiuttimet, kasettiluukku, kahva, antenni ja valot; etu +Z
	n.add_child(_radio)
	_radio.position.y = 0.26
	_radio.rotation.y = 0.12
	var musta := Color(0.1, 0.1, 0.12)
	B.mesh(_radio, B.boxm(Vector3(0.5, 0.24, 0.13)), Vector3(0, 0.12, 0), musta)
	B.mesh(_radio, B.boxm(Vector3(0.49, 0.045, 0.135)), Vector3(0, 0.212, 0), Color(0.6, 0.61, 0.64))
	B.mesh(_radio, B.boxm(Vector3(0.13, 0.085, 0.01)), Vector3(0, 0.085, 0.066), Color(0.2, 0.21, 0.24))
	B.mesh(_radio, B.boxm(Vector3(0.1, 0.05, 0.008)), Vector3(0, 0.09, 0.071), Color(0.72, 0.7, 0.62))
	for x: float in [-0.018, 0.018]:
		B.mesh(_radio, B.cyl(0.009, 0.009, 0.006, 12), Vector3(x, 0.09, 0.076), Color(0.12, 0.12, 0.12), Vector3(90, 0, 0))
	for s: float in [-1.0, 1.0]:
		B.mesh(_radio, B.cyl(0.082, 0.082, 0.012, 28), Vector3(s * 0.16, 0.1, 0.066), Color(0.55, 0.56, 0.6), Vector3(90, 0, 0))
		var kartio := B.mesh(_radio, B.cyl(0.068, 0.068, 0.014, 24), Vector3(s * 0.16, 0.1, 0.069), Color(0.16, 0.16, 0.18), Vector3(90, 0, 0))
		B.mesh(_radio, B.sphere(0.024, 14), Vector3(s * 0.16, 0.1, 0.071), Color(0.3, 0.3, 0.33))
		_radio_kartiot.append(kartio)
		B.mesh(_radio, B.boxm(Vector3(0.012, 0.09, 0.02)), Vector3(s * 0.2, 0.275, 0), musta)
	for k in 5:
		B.mesh(_radio, B.boxm(Vector3(0.024, 0.012, 0.03)), Vector3(-0.06 + k * 0.03, 0.242, 0.03), Color(0.75, 0.16, 0.12) if k == 0 else Color(0.8, 0.8, 0.8))
	B.mesh(_radio, B.boxm(Vector3(0.41, 0.016, 0.024)), Vector3(0, 0.322, 0), musta)
	B.tube(_radio, Vector3(0.22, 0.23, -0.05), Vector3(0.36, 0.62, -0.09), 0.003, Color(0.8, 0.8, 0.82))
	for k in 6:
		var led := B.mesh(_radio, B.boxm(Vector3(0.016, 0.009, 0.004)), Vector3(-0.05 + k * 0.02, 0.212, 0.069), Color.WHITE)
		_valot.append(led)
	var body := StaticBody3D.new()
	n.add_child(body)
	body.add_child(B.box_shape(Vector3(0.52, 0.6, 0.3), Vector3(0, 0.3, 0)))
	_soitin = AudioStreamPlayer3D.new()
	var s: AudioStream = load("res://assets/music/iskelma/%s.mp3" % BIISIT[_rng.randi() % BIISIT.size()])
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	_soitin.stream = s
	_soitin.unit_size = 6.0
	_soitin.bus = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"
	_radio.add_child(_soitin)
	_soitin.play()
	_nuotit = CPUParticles3D.new()  # nuotit leijuvat kaiuttimista, kun soi kovaa
	var nm := QuadMesh.new()
	nm.size = Vector2(0.11, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _nuottikuva()
	mat.vertex_color_use_as_albedo = true
	nm.material = mat
	_nuotit.mesh = nm
	_nuotit.amount = 10
	_nuotit.lifetime = 1.9
	_nuotit.direction = Vector3(0, 1, 0.15)
	_nuotit.spread = 38.0
	_nuotit.gravity = Vector3(0, 0.12, 0)
	_nuotit.initial_velocity_min = 0.35
	_nuotit.initial_velocity_max = 0.7
	_nuotit.color = Color(1.0, 0.88, 0.4)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.88, 0.4, 1))
	gr.set_color(1, Color(1, 0.6, 0.3, 0))
	_nuotit.color_ramp = gr
	_nuotit.position = Vector3(0, 0.32, 0.05)
	_radio.add_child(_nuotit)


func _nuottikuva() -> ImageTexture:
	var im := Image.create(44, 52, false, Image.FORMAT_RGBA8)
	for y in 52:
		for x in 44:
			var v := Vector2((x - 13.0) / 10.0, (y - 41.0) / 7.5).rotated(0.4)
			var pala := v.length() < 1.0 or (x >= 20 and x <= 23 and y > 6 and y < 42) or (x > 21 and x < 23 + (y - 5) * 0.9 and y > 5 and y < 22 and x < 38 and y > 5 + (x - 22) * 0.55)
			im.set_pixel(x, y, Color(1, 1, 1, 1) if pala else Color(1, 1, 1, 0))
	return ImageTexture.create_from_image(im)


func _vieraat() -> void:
	_joni = Looks.make(self, _ilman_rinkkaa(Looks.JONI))
	_joni.position = _p.joni
	_joni.rotation.y = B.yaw_to(Vector3(0.25, 0, 1))
	_joni.play("Dance", 0.0)
	_sina = Looks.make(self, Looks.player())
	_sina.position = _p.sina
	_sina.rotation.y = B.yaw_to(Vector3(-0.75, 0, 0.5))
	_sina.play("Idle", 0.0)
	Liiketyyli.rento(_sina)
	_esa = huone.seat_guest(Looks.ESA, _p.esa)
	Ote.hold(_sina, "_l", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	if variantti == "asema":  # mopopojat tulivat kutsumatta
		for k in 2:
			var c := Looks.make(self, [Amikset.LOOKS.values()[1], Ratsia.TEEN][k])
			c.position = [Vector3(0.0, 0, -1.05), Vector3(1.05, 0, -1.2)][k]
			c.rotation.y = B.yaw_to(Vector3([-0.2, -0.6][k], 0, 1))
			c.play(["Dance", "Idle"][k], 0.0)
			Liiketyyli.rento(c)
			_muut.append(c)
	for a: Array in [["Joni", _joni, 2.05], ["Sinä", _sina, 2.1], ["Esa", _esa, 1.55]]:
		_kuplat[a[0]] = B.bubble(a[1], Vector3(0, a[2], 0), Color.WHITE, 0.62)
	_maila = Mallit.maila("rauta")
	add_child(_maila)
	_maila.position = _p.joni + Vector3(-0.62, 0.02, -0.18)  # maila lattialla Jonin vieressä
	_maila.rotation_degrees = Vector3(88, 20, 0)
	_pallo = Mallit.pallo(1.5)
	add_child(_pallo)
	_pallo.position = _p.joni + Vector3(-0.2, 0.033, 0.45)


static func _ilman_rinkkaa(l: Dictionary) -> Dictionary:
	var o := l.duplicate()
	o.erase("sandels")
	return o


## Kuuntelija kävelee etuseinän takana (kameran puolella) ovelle ja painaa korvan oveen: nukkekodin leikattu seinä näyttää hänet.
func _rakenna_kuulija() -> void:
	var k: Dictionary = KUULIJAT[variantti]
	var look: Dictionary = Ratsia.COP if variantti == "asema" else k.look
	_hahmo = Looks.make(self, look)
	_hahmo.visible = false
	_kuplat[k.nimi] = B.bubble(_hahmo, Vector3(0, 1.95, 0), Color(1.0, 0.85, 0.7), 0.62)
	if variantti == "asema":
		_lampun_kiila = SpotLight3D.new()
		_lampun_kiila.light_color = Color(1.0, 0.95, 0.8)
		_lampun_kiila.light_energy = 0.0
		_lampun_kiila.spot_range = 8.0
		_lampun_kiila.spot_angle = 17.0
		_hahmo.add_child(_lampun_kiila)
		_lampun_kiila.position = Vector3(0.2, 1.25, -0.35)
	_kuulija_paikka(0.0)


## u 0 = käytävän päässä poissa näkyvistä, 1 = ovella.
func _kuulija_paikka(u: float) -> void:
	var z: float = _p.z + 0.62
	var x0: float = -float(_p.x) - 2.2
	var x1: float = float(_p.ovi) - 0.42
	_hahmo.position = Vector3(lerpf(x0, x1, u), 0, z)


func _kamera() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 43.0
	_cam.near = 0.1
	var zz: float = _p.z
	_cam.position = Vector3(0.12, 3.15, zz + 3.55)
	_cam.look_at_from_position(_cam.position, Vector3(0.1, 0.82, -0.1), Vector3.UP)
	_cam.current = true


func _valaistus() -> void:
	var disko := OmniLight3D.new()  # lämmin juhlavalo radion luona: sykkii musiikin mukana
	disko.name = "Juhlavalo"
	disko.light_color = Color(1.0, 0.62, 0.3)
	disko.light_energy = 0.5
	disko.omni_range = 4.0
	disko.position = Vector3(0, 2.0, 0.2)
	add_child(disko)
	for k in 9:  # paperiviirit katon rajassa takaseinällä
		var x := lerpf(-1.9, 1.9, k / 8.0)
		var y := 2.12 - 0.22 * (1.0 - pow(absf(k - 4.0) / 4.0, 2.0))
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.2, 0.22, 0.006)
		m.mesh = pm
		m.material_override = B.mat([Color(0.85, 0.2, 0.16), Color(0.95, 0.8, 0.25), Color(0.2, 0.42, 0.75), Color(0.3, 0.6, 0.3)][k % 4])
		m.rotation_degrees = Vector3(0, 0, 180)
		m.position = Vector3(x, y - 0.11, -float(_p.z) + 0.16)
		add_child(m)
		if k > 0:
			var ex := lerpf(-1.9, 1.9, (k - 1) / 8.0)
			var ey := 2.12 - 0.22 * (1.0 - pow(absf(k - 5.0) / 4.0, 2.0))
			B.tube(self, Vector3(ex, ey, -float(_p.z) + 0.16), Vector3(x, y, -float(_p.z) + 0.16), 0.004, Color(0.9, 0.88, 0.8))


# --- Pelin kulku ------------------------------------------------------------------------------------------------------

func aani() -> float:
	return 0.0 if _hys > 0.0 else nuppi / float(PORTAITA)


func volyymi(d: int) -> void:
	var u := clampi(nuppi + d, 0, PORTAITA)
	if u != nuppi:
		nuppi = u
		Sfx.play("liike", -10.0, 0.8 + 0.05 * nuppi)


func hys() -> void:
	if _hys > 0.0 or _hys_cd > 0.0 or _vaihe != "ilta":
		return
	_hys = HYS_KESTO
	_hys_cd = HYS_KESTO + HYS_TAUKO
	tunnelma = maxf(tunnelma - 0.012, 0.0)
	_iso("HYSSSS!", 0.9)
	Sfx.play("whoosh", -8.0, 1.6)
	for c: Node3D in [_joni] + _muut:
		if _chip.tila != "lyo" or c != _joni:
			c.play("Idle", 0.12)


## E: kiellä Jonia, kun hän on ottanut mailan.
func kiella() -> void:
	if _chip.tila != "aikoo":
		return
	_chip = {"tila": "", "t": 0.0, "seuraava": _rng.randf_range(9.0, 13.0)}
	_puhu("Sinä", EI.pick_random())
	_maila_pois()
	Sfx.play("valinta", -4.0)


func _process(delta: float) -> void:
	delta *= nopeus
	_kuva_t += delta
	_sana_t -= delta
	_teksti_t -= delta
	for n: String in _kupla_t:
		_kupla_t[n] = float(_kupla_t[n]) - delta
		if _kupla_t[n] <= 0.0 and is_instance_valid(_kuplat[n]):
			(_kuplat[n] as Label3D).text = ""
	match _vaihe:
		"alku":
			_t += delta
			if _t > 2.2:
				_vaihe = "ilta"
				_t = 0.0
		"ilta":
			_t += delta
			if automaatti != "":
				_tekoaly()
			else:
				_ohjaus()
			_ilta(delta)
		"loppu":
			_loppu_t += delta
			if _loppu_t > 0.8 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or _loppu_t > 6.0):
				_vaihe = "valmis"
				finished.emit(_tulos)
	_animoi(delta)
	_hud_c.queue_redraw()


func _ohjaus() -> void:
	if Input.is_action_just_pressed("forward") or Input.is_action_just_pressed("right"):
		volyymi(1)
	if Input.is_action_just_pressed("back") or Input.is_action_just_pressed("left"):
		volyymi(-1)
	if Input.is_action_just_pressed("jump"):
		hys()
	if Input.is_action_just_pressed("interact"):
		kiella()
	if Input.is_action_just_pressed("mount"):
		_lopeta(true)


func _ilta(delta: float) -> void:
	_hys = maxf(_hys - delta, 0.0)
	_hys_cd = maxf(_hys_cd - delta, 0.0)
	_pamaus = maxf(_pamaus - delta * 0.55, 0.0)
	melu = clampf(aani() * 0.92 + (0.06 if _hys <= 0.0 else 0.0) * (1 + _muut.size() * 0.5) + _pamaus, 0.0, 1.2)
	if kuulija.tila != "kiinni":
		tunnelma += delta * (0.0008 + 0.0185 * pow(aani(), 1.15))
		if aani() < 0.15 and _hys <= 0.0:
			tunnelma -= delta * 0.006  # hiljainen tupari hyytyy
	tunnelma = clampf(tunnelma, 0.0, 1.0)
	_kuulija(delta)
	_chippi(delta)
	_esan_t -= delta
	if _esan_t <= 0.0 and kuulija.tila == "poissa" and _chip.tila == "":
		_esan_t = _rng.randf_range(17.0, 24.0)
		_puhu("Esa", ESAN.pick_random())
	if tunnelma >= 1.0:
		_paata("tunnelma")
	elif _t >= KESTO:
		_paata("kello")


func _kuulija(delta: float) -> void:
	kuulija.t += delta
	var k: Dictionary = KUULIJAT[variantti]
	match kuulija.tila:
		"poissa":
			if kuulija.t > kuulija.kesto:
				_kuulija_tila("tulossa", _rng.randf_range(2.6, 3.4))
				_teksti = (k.tulo as Array).pick_random()
				_teksti_t = 2.4
				if variantti == "kiertotie":
					Sfx.play_at(to_global(Vector3(-_p.x - 1.5, 1, _p.z)), "door", -8.0)
				elif variantti == "gasthaus":
					Sfx.play_at(to_global(Vector3(-_p.x - 1.5, 1, _p.z)), "kilahdus", -4.0)
				else:
					Sfx.play_at(to_global(Vector3(-_p.x - 1.5, 1, _p.z)), "autonovi", -4.0)
		"tulossa":
			var u: float = clampf(kuulija.t / kuulija.kesto, 0.0, 1.0)
			_kuulija_paikka(u)
			if fmod(kuulija.t, 0.45) < delta:
				Sfx.play_at(_hahmo.global_position, "askel_puu", -4.0 + 6.0 * u)
			if u >= 1.0:
				_kuulija_tila("ovella", _rng.randf_range(2.6, 3.9))
				_liikaa = 0.0
		"ovella":
			if melu > RAJA:
				_liikaa += delta * (1.0 + (melu - RAJA) * 2.0)
				if _liikaa > 0.55:
					_kiinni()
					return
			else:
				_liikaa = maxf(_liikaa - delta * 0.8, 0.0)
			if kuulija.t > kuulija.kesto:
				_kuulija_tila("lahtee", 2.6)
				tunnelma = minf(tunnelma + 0.03, 1.0)
		"kiinni":
			if kuulija.t > kuulija.kesto:
				if varoitukset >= VAROITUKSIA:
					_paata("ulos")
				else:
					_kuulija_tila("lahtee", 2.6)
		"lahtee":
			_kuulija_paikka(1.0 - clampf(kuulija.t / kuulija.kesto, 0.0, 1.0))
			if fmod(kuulija.t, 0.45) < delta:
				Sfx.play_at(_hahmo.global_position, "askel_puu", -8.0)
			if kuulija.t > kuulija.kesto:
				_kuulija_tila("poissa", _rng.randf_range(6.5, 11.0) * lerpf(1.0, 0.72, _t / KESTO))


func _kuulija_tila(tila: String, kesto: float) -> void:
	kuulija = {"tila": tila, "t": 0.0, "kesto": kesto}
	_hahmo.visible = tila != "poissa"
	match tila:
		"tulossa", "lahtee":
			_hahmo.rotation.y = B.yaw_to(Vector3(1.0 if tila == "tulossa" else -1.0, 0, 0))
			_hahmo.play("Walk", 0.15)
			_hahmo.clear_ik()
		"ovella":  # korva oveen: vartalo kääntyy viistoon ovea kohti ja nojaa eteen
			_hahmo.rotation.y = B.yaw_to(Vector3(0.75, 0, -0.65))
			_hahmo.play("Crouch_Idle" if variantti != "asema" else "Idle", 0.25)
		"kiinni":
			_hahmo.rotation.y = B.yaw_to(Vector3(-0.35, 0, -1.0))
			_hahmo.play("Idle_Talking", 0.15)
	if _lampun_kiila != null:
		_lampun_kiila.light_energy = 0.0 if tila == "poissa" else 5.0


func _kiinni() -> void:
	varoitukset += 1
	tunnelma = maxf(tunnelma - 0.1, 0.0)
	_kuulija_tila("kiinni", 2.9)
	_hys = 2.6
	_hys_cd = 3.4
	_chip = {"tila": "", "t": 0.0, "seuraava": _rng.randf_range(8.0, 12.0)}
	_maila_pois()
	Sfx.play_at(to_global(Vector3(_p.ovi, 1.2, _p.z)), "koputus", 5.0)
	_iso("KOP KOP KOP!", 1.3)
	Sfx.palaute("vaara")
	var k: Dictionary = KUULIJAT[variantti]
	_puhu(k.nimi, k.kiinni[mini(varoitukset, 3) - 1])


# --- Jonin chippi -----------------------------------------------------------------------------------------------------

func _chippi(delta: float) -> void:
	match _chip.tila:
		"":
			if kuulija.tila == "kiinni" or _hys > 0.0:
				return
			_chip.seuraava = float(_chip.seuraava) - delta
			if _chip.seuraava <= 0.0 and _t < KESTO - 5.0:
				_chip = {"tila": "aikoo", "t": 0.0}
				_ota_maila()
				_puhu("Joni", CHIPIT[chipit % CHIPIT.size()])
		"aikoo":
			_chip.t += delta
			_lyonti.asento(smoothstep(0.0, 1.0, clampf((float(_chip.t) - 0.6) / 1.0, 0.0, 1.0)) * 0.8, 0.9)
			if _chip.t > CHIP_AIKOO:
				_chip = {"tila": "lyo", "t": 0.0, "lahti": false}
		"lyo":
			_chip.t += delta
			var u: float = lerpf(0.8, 3.0, clampf(float(_chip.t) / 0.62, 0.0, 1.0))
			_lyonti.asento(u, 0.95)
			if u >= 2.0 and not _chip.lahti:
				_chip.lahti = true
				_pallo_lentoon()
			if _chip.t > 1.9:
				_chip = {"tila": "", "t": 0.0, "seuraava": _rng.randf_range(10.0, 15.0)}
				_maila_pois()
	if _pallo_t >= 0.0:
		_pallon_lento(delta)


func _ota_maila() -> void:
	_joni.play("Idle", 0.2)
	_maila.visible = false
	_lyonti = Lyonti.new(_joni, "rauta")
	_lyonti.aseta(_p.joni + Vector3(-0.1, 0.02, 0.72), Vector3(1, 0, -0.12).normalized())
	_pallo.position = _p.joni + Vector3(-0.1, 0.033, 0.72)
	_pallo.visible = true


func _maila_pois() -> void:
	if _lyonti != null:
		_lyonti.vapauta()
		_lyonti = null
	_maila.visible = true
	_joni.position = _p.joni
	_joni.rotation.y = B.yaw_to(Vector3(0.25, 0, 1))
	if _vaihe == "ilta" and _hys <= 0.0:
		_joni.play("Dance", 0.3)


## Pallo kimpoilee huoneessa: seinä, katto, takaseinä ja lattia; jokainen osuma kolahtaa, ja yksi niistä hajottaa jotain.
func _pallo_lentoon() -> void:
	chipit += 1
	var a: Vector3 = _pallo.position
	var hx: float = _p.x - 0.12
	var hz: float = _p.z - 0.12
	_polku = [a, Vector3(hx, 1.25, a.z - 0.35), Vector3(0.3, 2.25, -hz * 0.55), Vector3(-1.1, 1.45, -hz), Vector3(-hx * 0.72, 0.05, 0.2),
		Vector3(-0.4, 0.55, 0.8), Vector3(0.1, 0.033, 1.15)]
	_pallo_t = 0.0
	Sfx.play_at(_pallo.global_position, "golf_lyonti", 0.0)
	_iso("FORE!", 0.9)
	_pamaus = 0.35


func _pallon_lento(delta: float) -> void:
	var ed := int(_pallo_t)
	_pallo_t += delta * (6.5 if _pallo_t < 3.0 else 3.6)
	var i := int(_pallo_t)
	if i >= _polku.size() - 1:
		_pallo.position = _polku[-1]
		_pallo_t = -1.0
		return
	if i > ed:
		var p := to_global(_polku[i])
		if i == 3:
			rikki += 1
			tunnelma = minf(tunnelma + 0.055, 1.0)
			Sfx.play_at(p, "glass", -2.0)
			_iso("KILINÄ!", 0.8)
			_sirpaleet(_polku[i])
			_puhu("Joni", HAJOSI[(rikki - 1) % HAJOSI.size()])
			_pamaus = 0.75
		else:
			Sfx.play_at(p, "koputus", -2.0, 1.4)
			_pamaus = maxf(_pamaus, 0.45)
	var f := _pallo_t - i
	var q: Vector3 = (_polku[i] as Vector3).lerp(_polku[i + 1], f)
	_pallo.position = q + Vector3(0, 0.25 * f * (1.0 - f) * 4.0 * (0.5 if i < 3 else 1.0), 0)


func _sirpaleet(p: Vector3) -> void:
	var s := CPUParticles3D.new()
	s.emitting = true
	s.one_shot = true
	s.amount = 22
	s.lifetime = 0.9
	s.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.035, 0.028, 0.008)
	m.material = B.mat(Color(0.86, 0.9, 0.92))
	s.mesh = m
	s.direction = Vector3(0, 0.6, 1)
	s.spread = 55.0
	s.initial_velocity_min = 0.8
	s.initial_velocity_max = 2.2
	s.angular_velocity_min = -400.0
	s.angular_velocity_max = 400.0
	add_child(s)
	s.position = p
	s.finished.connect(s.queue_free)


# --- Animaatio ja äänet -----------------------------------------------------------------------------------------------

func _animoi(_delta: float) -> void:
	var a := aani() if _vaihe != "loppu" else 0.3
	_soitin.volume_db = lerpf(-34.0, 3.0, pow(a, 0.5)) if a > 0.01 else -60.0
	var isku := absf(sin(_kuva_t * 6.6))
	for k: Node3D in _radio_kartiot:
		k.position.z = 0.069 + 0.006 * isku * a
	_radio.scale = Vector3.ONE * (1.0 + 0.02 * isku * a * a)
	for k in _valot.size():
		var paalla: bool = a * 6.0 * (0.55 + 0.45 * isku) > k
		(_valot[k] as MeshInstance3D).material_override = B.unshaded([Color(0.3, 1.0, 0.35), Color(1.0, 0.85, 0.2), Color(1.0, 0.25, 0.15)][k / 2] if paalla else Color(0.12, 0.14, 0.12))
	_nuotit.emitting = a > 0.35
	(get_node("Juhlavalo") as OmniLight3D).light_energy = 0.25 + a * (0.45 + 0.5 * isku)
	if _hys <= 0.0 and _hys_cd > 0.0 and _hys_cd < HYS_TAUKO and _vaihe == "ilta" and _chip.tila == "" and _joni.current() != "Dance":
		_joni.play("Dance", 0.3)
		if not _muut.is_empty():
			_muut[0].play("Dance", 0.3)


# --- Loppu ------------------------------------------------------------------------------------------------------------

func _paata(miten: String) -> void:
	_vaihe = "loppu"
	_loppu_t = 0.0
	_hys = 0.0
	_tulos = {"luovutti": false, "miten": miten, "tunnelma": tunnelma, "varoitukset": varoitukset, "rikki": rikki, "chipit": chipit}
	if _hahmo.visible and miten != "ulos":
		_hahmo.visible = false
	_maila_pois()
	_joni.play("Idle_Talking", 0.3)
	Sfx.palaute("onnistuminen" if miten != "ulos" else "havio")
	_puhu("Joni", {"tunnelma": "Tää on paras kämppä Oulujärven tällä puolen! Nyt SIITARIIN!", "kello": "Kello on kymmenen. Siitarissa on karaoke. Lähetään!",
		"ulos": "No niin. Siitariin sitten. Me ei oltu ees kovaäänisiä!"}[miten])


func _lopeta(luovutti: bool) -> void:
	if _vaihe == "valmis":
		return
	_vaihe = "valmis"
	finished.emit({"luovutti": luovutti, "miten": "luovutti", "tunnelma": tunnelma, "varoitukset": varoitukset, "rikki": rikki, "chipit": chipit})


## Esc-ryhmä: main.gd kutsuu.
func esc_lopeta() -> void:
	_lopeta(true)


# --- Testin tekoäly ---------------------------------------------------------------------------------------------------

func _tekoaly() -> void:
	match automaatti:
		"kova":
			nuppi = PORTAITA
		"hiljainen":
			nuppi = 2
		"taitava":
			var vaara: bool = kuulija.tila == "ovella" or (kuulija.tila == "tulossa" and kuulija.t > float(kuulija.kesto) - 0.5)
			nuppi = 2 if vaara else 8
			if _chip.tila == "aikoo" and _chip.t > 0.5 and kuulija.tila != "poissa":
				kiella()
			if _chip.tila == "aikoo" and kuulija.tila == "poissa" and kuulija.t > float(kuulija.kesto) - 1.5:
				kiella()


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _rakenna_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_piirra)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_keys.set_text("%s volyymi   %s hys!   %s kiellä Jonia   %s lopeta" % [Settings.pair("forward", "back"), Settings.cap("jump"),
		Settings.cap("interact"), Settings.cap("mount")])


func _puhu(kuka: String, t: String) -> void:
	for n: String in _kuplat:
		if n != kuka and n != KUULIJAT[variantti].nimi:
			(_kuplat[n] as Label3D).text = ""
	var k: Label3D = _kuplat.get(kuka)
	if k == null:
		return
	k.text = t
	Sfx.speak("pelaaja" if kuka == "Sinä" else "muu", t)
	_kupla_t[kuka] = maxf(2.0, 0.9 + t.length() * 0.05)


func _iso(t: String, s: float) -> void:
	_sana = t
	_sana_t = s


func _kirj(p: Vector2, t: String, koko: int, vari := Color(0.98, 0.94, 0.84), w := -1.0, tas := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := ThemeDB.fallback_font
	_hud_c.draw_string_outline(f, p, t, tas, w, koko, 5, Color(0.05, 0.03, 0.02, 0.85))
	_hud_c.draw_string(f, p, t, tas, w, koko, vari)


func _piirra() -> void:
	var s := _hud_c.size
	_piirra_radio(s)
	_piirra_ovi(s)
	if _teksti_t > 0.0:
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 46.0
		var r := Rect2((s.x - w) / 2.0, 22, w, 46)
		MG.box(_hud_c, r, Color(0.98, 0.94, 0.82, 0.94), 10, 4, Color(0.35, 0.25, 0.15), 2)
		_hud_c.draw_string(f, r.position + Vector2(23, 31), _teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.2, 0.14, 0.08))
	if _sana_t > 0.0:  # alalaidassa etuseinän kohdalla: ylhäällä ovat puhekuplat
		var a := clampf(_sana_t * 3.0, 0.0, 1.0)
		var k := 1.0 + 0.15 * sin(_sana_t * 38.0) * a
		var f2 := ThemeDB.fallback_font
		_hud_c.draw_string_outline(f2, Vector2(0, s.y * 0.88), _sana, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(54 * k), 14, Color(0.15, 0.06, 0.02, a))
		_hud_c.draw_string(f2, Vector2(0, s.y * 0.88), _sana, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(54 * k), Color(1.0, 0.82, 0.3, a))
	if _vaihe == "loppu":
		_piirra_loppu(s)


## Kasettiradion etulevy: kello, tunnelma (kasettinauhan täyttö), VU-mittari punaisella rajalla ja volyyminuppi.
func _piirra_radio(s: Vector2) -> void:
	var r := Rect2(18, 0, 396, 158)
	_hud_c.draw_set_transform(Vector2(0, s.y - 158.0 * RADIO_K - 14.0), 0.0, Vector2.ONE * RADIO_K)
	MG.box(_hud_c, r, Color(0.13, 0.13, 0.15, 0.95), 12, 6, Color(0.55, 0.56, 0.6), 3)
	_hud_c.draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 30)), Color(0.62, 0.63, 0.66))
	_hud_c.draw_rect(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 4)), Color(0.8, 0.81, 0.84))
	var f := ThemeDB.fallback_font
	_hud_c.draw_string(f, r.position + Vector2(18, 30), "TUPARIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.12, 0.1, 0.1))
	var m := lerpf(KELLO.x, KELLO.y, clampf(_t / KESTO, 0.0, 1.0)) if _vaihe != "alku" else KELLO.x
	_hud_c.draw_rect(Rect2(r.end.x - 88, r.position.y + 11, 70, 24), Color(0.05, 0.08, 0.05))
	_hud_c.draw_string(f, Vector2(r.end.x - 84, r.position.y + 30), "%d.%02d" % [int(m / 60.0), int(m) % 60], HORIZONTAL_ALIGNMENT_CENTER, 62, 19, Color(0.45, 1.0, 0.45))
	# Kasetti: kelat pyörivät, nauha siirtyy vasemmalta oikealle tunnelman mukaan.
	var k := Rect2(r.position + Vector2(14, 48), Vector2(150, 96))
	MG.box(_hud_c, k, Color(0.78, 0.74, 0.62), 8, 0, Color(0.3, 0.27, 0.22), 2)
	_hud_c.draw_rect(Rect2(k.position + Vector2(10, 8), Vector2(130, 24)), Color(0.97, 0.95, 0.88))
	_hud_c.draw_string(f, k.position + Vector2(16, 26), "TUNNELMA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.12, 0.1))
	_hud_c.draw_rect(Rect2(k.position + Vector2(24, 38), Vector2(102, 44)), Color(0.2, 0.18, 0.17))
	var py := _kuva_t * (1.0 + 4.0 * aani())
	for i in 2:
		var c := k.position + Vector2(50 + i * 50, 60)
		var u := tunnelma if i == 1 else 1.0 - tunnelma
		_hud_c.draw_circle(c, 9.0 + 12.0 * u, Color(0.42, 0.2, 0.12))
		_hud_c.draw_circle(c, 8.5, Color(0.93, 0.92, 0.88))
		for q in 6:
			var d := Vector2.from_angle(py + q * TAU / 6.0)
			_hud_c.draw_line(c + d * 3.5, c + d * 7.5, Color(0.2, 0.18, 0.17), 2.5)
	_hud_c.draw_string(f, k.position + Vector2(0, 94), "%d %%" % roundi(tunnelma * 100.0), HORIZONTAL_ALIGNMENT_CENTER, k.size.x, 13, Color(0.25, 0.16, 0.1))
	# VU-mittari: neula ja punainen alue kuuntelijan rajasta ylöspäin.
	var v := Rect2(r.position + Vector2(176, 48), Vector2(130, 96))
	MG.box(_hud_c, v, Color(0.96, 0.9, 0.7), 6, 0, Color(0.25, 0.22, 0.18), 2)
	var o := v.position + Vector2(65, 86)
	var kulma := func(x: float) -> float: return lerpf(-PI * 0.82, -PI * 0.18, clampf(x, 0.0, 1.0))
	_hud_c.draw_arc(o, 62, kulma.call(0.0), kulma.call(RAJA), 16, Color(0.15, 0.35, 0.18), 5.0)
	_hud_c.draw_arc(o, 62, kulma.call(RAJA), kulma.call(1.0), 24, Color(0.8, 0.14, 0.1), 7.0)
	for q in 11:
		var d2 := Vector2.from_angle(kulma.call(q / 10.0))
		_hud_c.draw_line(o + d2 * 54, o + d2 * 60, Color(0.2, 0.16, 0.12), 1.5)
	var n := Vector2.from_angle(kulma.call(melu + sin(_kuva_t * 23.0) * 0.012 * melu))
	_hud_c.draw_line(o, o + n * 58, Color(0.1, 0.08, 0.08), 3.0)
	_hud_c.draw_circle(o, 6.0, Color(0.1, 0.08, 0.08))
	_hud_c.draw_string(f, v.position + Vector2(0, 72), "MELU", HORIZONTAL_ALIGNMENT_CENTER, 130, 13, Color(0.35, 0.22, 0.12))
	# Volyyminuppi.
	var c2 := r.position + Vector2(350, 92)
	for q in PORTAITA + 1:
		var d3 := Vector2.from_angle(PI * 0.75 + PI * 1.5 * q / PORTAITA)
		_hud_c.draw_line(c2 + d3 * 34, c2 + d3 * 40, Color(1.0, 0.75, 0.25) if q <= nuppi else Color(0.4, 0.4, 0.42), 3.0)
	_hud_c.draw_circle(c2 + Vector2(1, 3), 30.0, Color(0, 0, 0, 0.5))
	_hud_c.draw_circle(c2, 29.0, Color(0.7, 0.71, 0.74))
	_hud_c.draw_circle(c2, 24.0, Color(0.36, 0.37, 0.4))
	_hud_c.draw_arc(c2, 26.0, -PI * 0.9, -PI * 0.2, 16, Color(0.95, 0.95, 0.97), 3.0)
	var d4 := Vector2.from_angle(PI * 0.75 + PI * 1.5 * nuppi / PORTAITA)
	_hud_c.draw_line(c2 + d4 * 9, c2 + d4 * 23, Color(1.0, 0.95, 0.9), 4.0)
	_kirj(r.position + Vector2(308, 148), "VOLYYMI", 13, Color(0.85, 0.85, 0.88), 84, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_c.draw_set_transform(Vector2.ZERO)


## Ovi ja kuuntelija oikeassa yläkulmassa: jalanjäljet lähestyvät ovea, huomautukset rasteina ovessa.
func _piirra_ovi(s: Vector2) -> void:
	var r := Rect2(s.x - 272, 16, 254, 96)
	MG.box(_hud_c, r, Color(0.2, 0.15, 0.11, 0.92), 10, 4, Color(0.75, 0.62, 0.42), 2)
	var k: Dictionary = KUULIJAT[variantti]
	var ov := Rect2(r.end.x - 62, r.position.y + 12, 46, 72)
	MG.solid(_hud_c, ov, Color(0.52, 0.34, 0.2))
	for y: float in [6.0, 39.0]:
		_hud_c.draw_rect(Rect2(ov.position + Vector2(7, y), Vector2(32, 27)), Color(0.4, 0.25, 0.14), false, 2.0)
	_hud_c.draw_circle(ov.position + Vector2(7, 38), 3.2, Color(0.9, 0.78, 0.4))
	_kirj(r.position + Vector2(14, 28), k.nimi if kuulija.tila != "poissa" else "Käytävä", 18)
	var u := 0.0
	match kuulija.tila:
		"tulossa": u = clampf(kuulija.t / kuulija.kesto, 0.0, 1.0)
		"ovella", "kiinni": u = 1.0
		"lahtee": u = 1.0 - clampf(kuulija.t / kuulija.kesto, 0.0, 1.0)
	for q in 7:
		if kuulija.tila == "poissa" or q / 6.0 > u + 0.02:
			continue
		var p := r.position + Vector2(24 + q * 24, 52 + (q % 2) * 9)
		var a := 1.0 if q / 6.0 > u - 0.2 else 0.45
		_hud_c.draw_set_transform(p, PI * 0.5, Vector2(1, 1.7))
		_hud_c.draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.86, 0.6, a))
		_hud_c.draw_circle(Vector2(0, 5), 2.6, Color(1.0, 0.86, 0.6, a))
		_hud_c.draw_set_transform(Vector2.ZERO)
	if kuulija.tila == "ovella":
		var h := 0.5 + 0.5 * sin(_kuva_t * 9.0)
		_hud_c.draw_arc(ov.get_center(), 34.0 + h * 5.0, PI * 0.72, PI * 1.28, 14, Color(1.0, 0.4, 0.2, 0.9), 3.5)
		_hud_c.draw_arc(ov.get_center(), 44.0 + h * 5.0, PI * 0.76, PI * 1.24, 14, Color(1.0, 0.4, 0.2, 0.55), 3.0)
	for q in VAROITUKSIA:
		var c := r.position + Vector2(24 + q * 26, 82)
		_hud_c.draw_circle(c, 8.0, Color(0.1, 0.07, 0.05))
		if q < varoitukset:
			_hud_c.draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Color(1.0, 0.3, 0.2), 4.0)
			_hud_c.draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), Color(1.0, 0.3, 0.2), 4.0)


func _piirra_loppu(s: Vector2) -> void:
	var a := clampf(_loppu_t * 3.0, 0.0, 1.0)
	var r := Rect2(s.x / 2.0 - 250, s.y * 0.5 - 20 + (1.0 - a) * 30.0, 500, 150)
	MG.box(_hud_c, r, Color(0.98, 0.94, 0.82, 0.96 * a), 12, 8, Color(0.4, 0.26, 0.14), 3)
	var f := ThemeDB.fallback_font
	var ots: String = {"tunnelma": "TUPARIT KATOSSA!", "kello": "HYVÄT TUPARIT", "ulos": "HÄÄTÖ OMISTA TUPAREISTA"}.get(_tulos.miten, "")
	var c := Color(0.3, 0.14, 0.06, a)
	_hud_c.draw_string(f, r.position + Vector2(0, 46), ots, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, c)
	_hud_c.draw_string(f, r.position + Vector2(0, 84), "Tunnelma %d %%   Huomautuksia %d   Rikki %d" % [roundi(tunnelma * 100.0), varoitukset, rikki], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, c)
	_hud_c.draw_string(f, r.position + Vector2(0, 124), Settings.cap("interact") + " Siitariin", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.45, 0.3, 0.16, a))
